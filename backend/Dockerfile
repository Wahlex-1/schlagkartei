FROM ghcr.io/astral-sh/uv:0.12.2 AS uv

FROM python:3.12.13-slim-trixie

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    UV_PYTHON_DOWNLOADS=never

COPY --from=uv /uv /usr/local/bin/uv

# pdftotext reads the FNN and the Weinbaukartei (ADR-057).
RUN apt-get update \
    && apt-get install -y --no-install-recommends poppler-utils \
    && rm -rf /var/lib/apt/lists/*

RUN useradd --create-home --uid 1000 app
WORKDIR /srv

COPY pyproject.toml uv.lock .python-version ./
RUN uv sync --frozen --no-dev --no-install-project

COPY alembic.ini ./
COPY migrations ./migrations
COPY app ./app

# Mount point of the photo volume; a new named volume takes over the owner.
RUN mkdir -p /srv/photos /srv/documents /srv/weingut && chown app:app /srv/photos /srv/documents /srv/weingut

USER app
ENV PATH="/srv/.venv/bin:$PATH"
EXPOSE 8000

# Migrations run on start; the compose setup has a single api instance.
CMD ["sh", "-c", "alembic upgrade head && exec uvicorn app.main:create_app --factory --host 0.0.0.0 --port 8000 --proxy-headers"]
