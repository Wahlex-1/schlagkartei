"""Model providers for the assistant (ADR-095): Anthropic and OpenAI with the farm's key.

Both run the same loop: the model asks for tools, the server answers them, until the
model writes its reply or the number of calls reaches the limit.
"""

import json
from collections.abc import Awaitable, Callable
from dataclasses import dataclass
from typing import Any, Protocol

import anthropic
import openai

from app.assistant.tools import Tool
from app.models import AssistantProvider

# Offered in the app; the farm manager may also type another model name.
MODELS: dict[AssistantProvider, list[str]] = {
    AssistantProvider.anthropic: ["claude-haiku-5-5", "claude-sonnet-5-5", "claude-opus-5-5"],
    AssistantProvider.openai: ["gpt-5-mini", "gpt-5", "gpt-5-nano"],
}
DEFAULT_MODEL = {p: models[0] for p, models in MODELS.items()}

# Models that take output_config.effort; others get the plain request.
_EFFORT_MODELS = frozenset({"claude-opus-5-5", "claude-sonnet-5-5", "claude-haiku-5-5"})
# Models with the server-side refusal fallback ("default" routes by refusal category).
_FALLBACK_MODELS = frozenset({"claude-opus-5-5", "claude-sonnet-5-5"})
_FALLBACK_BETA = "server-side-fallback-2026-07-01"

MAX_OUTPUT_TOKENS = 4096
TIMEOUT_S = 60.0


class ProviderError(Exception):
    """A failure shown to the person by its code (app l10n)."""

    def __init__(self, code: str, detail: str = "") -> None:
        super().__init__(code)
        self.code = code
        self.detail = detail


@dataclass
class Turn:
    role: str  # "user" | "assistant"
    text: str


@dataclass
class RunResult:
    text: str
    input_tokens: int = 0
    output_tokens: int = 0
    calls: int = 0


ToolCaller = Callable[[str, dict[str, Any]], Awaitable[Any]]


class Provider(Protocol):
    async def run(
        self,
        *,
        system: str,
        turns: list[Turn],
        tools: list[Tool],
        call_tool: ToolCaller,
        max_calls: int,
    ) -> RunResult: ...


def _dump(value: Any) -> str:
    return json.dumps(value, ensure_ascii=False, default=str)


class AnthropicProvider:
    def __init__(self, api_key: str, model: str) -> None:
        self.model = model
        self.client = anthropic.AsyncAnthropic(api_key=api_key, timeout=TIMEOUT_S, max_retries=2)

    async def _create(self, **kwargs: Any) -> Any:
        if self.model in _EFFORT_MODELS:
            # Short chat answers: low effort keeps cost and waiting down.
            kwargs["output_config"] = {"effort": "low"}
        if self.model in _FALLBACK_MODELS:
            return await self.client.beta.messages.create(
                betas=[_FALLBACK_BETA], fallbacks="default", **kwargs
            )
        return await self.client.messages.create(**kwargs)

    async def run(
        self,
        *,
        system: str,
        turns: list[Turn],
        tools: list[Tool],
        call_tool: ToolCaller,
        max_calls: int,
    ) -> RunResult:
        specs = [
            {"name": t.name, "description": t.description, "input_schema": t.schema} for t in tools
        ]
        messages: list[dict[str, Any]] = [{"role": t.role, "content": t.text} for t in turns]
        result = RunResult(text="")
        try:
            while True:
                response = await self._create(
                    model=self.model,
                    max_tokens=MAX_OUTPUT_TOKENS,
                    system=system,
                    tools=specs,
                    messages=messages,
                )
                result.calls += 1
                result.input_tokens += response.usage.input_tokens or 0
                result.output_tokens += response.usage.output_tokens or 0
                if response.stop_reason == "refusal":
                    raise ProviderError("assistant_refused")
                text = "".join(b.text for b in response.content if b.type == "text").strip()
                uses = [b for b in response.content if b.type == "tool_use"]
                if response.stop_reason != "tool_use" or not uses:
                    result.text = text
                    return result
                if result.calls >= max_calls:
                    result.text = text
                    raise ProviderError("assistant_too_many_steps")
                # The whole content goes back unchanged, thinking blocks included.
                messages.append({"role": "assistant", "content": response.content})
                outputs = []
                for use in uses:
                    output = await call_tool(use.name, dict(use.input or {}))
                    block: dict[str, Any] = {
                        "type": "tool_result",
                        "tool_use_id": use.id,
                        "content": _dump(output),
                    }
                    if isinstance(output, dict) and "error" in output:
                        block["is_error"] = True
                    outputs.append(block)
                # All results of one turn in a single message.
                messages.append({"role": "user", "content": outputs})
        except (anthropic.AuthenticationError, anthropic.PermissionDeniedError) as exc:
            raise ProviderError("assistant_key_invalid", str(exc)) from exc
        except anthropic.NotFoundError as exc:
            raise ProviderError("assistant_model_unknown", str(exc)) from exc
        except anthropic.RateLimitError as exc:
            raise ProviderError("assistant_provider_busy", str(exc)) from exc
        except anthropic.BadRequestError as exc:
            code = (
                "assistant_no_credit"
                if "credit" in str(exc).lower()
                else "assistant_provider_error"
            )
            raise ProviderError(code, str(exc)) from exc
        except anthropic.APIStatusError as exc:
            raise ProviderError("assistant_provider_error", str(exc)) from exc
        except anthropic.APIConnectionError as exc:
            raise ProviderError("assistant_provider_unreachable", str(exc)) from exc


class OpenAIProvider:
    def __init__(self, api_key: str, model: str) -> None:
        self.model = model
        self.client = openai.AsyncOpenAI(api_key=api_key, timeout=TIMEOUT_S, max_retries=2)

    async def run(
        self,
        *,
        system: str,
        turns: list[Turn],
        tools: list[Tool],
        call_tool: ToolCaller,
        max_calls: int,
    ) -> RunResult:
        specs = [
            {
                "type": "function",
                "function": {"name": t.name, "description": t.description, "parameters": t.schema},
            }
            for t in tools
        ]
        messages: list[dict[str, Any]] = [{"role": "system", "content": system}]
        messages += [{"role": t.role, "content": t.text} for t in turns]
        result = RunResult(text="")
        try:
            while True:
                response = await self.client.chat.completions.create(
                    model=self.model,
                    messages=messages,  # type: ignore[arg-type]
                    tools=specs,  # type: ignore[arg-type]
                    max_completion_tokens=MAX_OUTPUT_TOKENS,
                )
                result.calls += 1
                if response.usage:
                    result.input_tokens += response.usage.prompt_tokens or 0
                    result.output_tokens += response.usage.completion_tokens or 0
                choice = response.choices[0]
                if choice.finish_reason == "content_filter":
                    raise ProviderError("assistant_refused")
                message = choice.message
                calls = [c for c in message.tool_calls or [] if c.type == "function"]
                if not calls:
                    result.text = (message.content or "").strip()
                    return result
                if result.calls >= max_calls:
                    result.text = (message.content or "").strip()
                    raise ProviderError("assistant_too_many_steps")
                messages.append(
                    {
                        "role": "assistant",
                        "content": message.content,
                        "tool_calls": [
                            {
                                "id": c.id,
                                "type": "function",
                                "function": {
                                    "name": c.function.name,
                                    "arguments": c.function.arguments,
                                },
                            }
                            for c in calls
                        ],
                    }
                )
                for c in calls:
                    try:
                        args = json.loads(c.function.arguments or "{}")
                    except json.JSONDecodeError:
                        output: Any = {"error": "Argumente sind kein gültiges JSON"}
                    else:
                        output = await call_tool(
                            c.function.name, args if isinstance(args, dict) else {}
                        )
                    messages.append(
                        {"role": "tool", "tool_call_id": c.id, "content": _dump(output)}
                    )
        except (openai.AuthenticationError, openai.PermissionDeniedError) as exc:
            raise ProviderError("assistant_key_invalid", str(exc)) from exc
        except openai.NotFoundError as exc:
            raise ProviderError("assistant_model_unknown", str(exc)) from exc
        except openai.RateLimitError as exc:
            code = (
                "assistant_no_credit"
                if "insufficient_quota" in str(exc)
                else "assistant_provider_busy"
            )
            raise ProviderError(code, str(exc)) from exc
        except openai.APIStatusError as exc:
            raise ProviderError("assistant_provider_error", str(exc)) from exc
        except openai.APIConnectionError as exc:
            raise ProviderError("assistant_provider_unreachable", str(exc)) from exc


ProviderFactory = Callable[[AssistantProvider, str, str], Provider]


def make_provider(provider: AssistantProvider, api_key: str, model: str) -> Provider:
    if provider == AssistantProvider.anthropic:
        return AnthropicProvider(api_key, model)
    return OpenAIProvider(api_key, model)
