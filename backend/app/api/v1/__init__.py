from fastapi import APIRouter

from app.api.v1 import (
    admin,
    alerts,
    auth,
    backup,
    benchmark,
    costs,
    health,
    land,
    machines,
    plot_groups,
    plot_import,
    plots,
    products,
    reports,
    research,
    settings,
    spray_applications,
    spray_plans,
    stock,
    sync,
    task_tracks,
    tasks,
    weingut,
    work,
    work_sessions,
)

router = APIRouter(prefix="/api/v1")
router.include_router(health.router)
router.include_router(auth.router)
router.include_router(admin.router)
router.include_router(backup.router)
router.include_router(plots.router)
router.include_router(plot_import.router)
router.include_router(research.router)
router.include_router(benchmark.router)
router.include_router(plot_groups.router)
router.include_router(products.router)
router.include_router(stock.router)
router.include_router(spray_plans.router)
router.include_router(spray_applications.router)
router.include_router(tasks.router)
router.include_router(task_tracks.router)
router.include_router(alerts.router)
router.include_router(work.router)
router.include_router(machines.router)
router.include_router(land.router)
router.include_router(work_sessions.router)
router.include_router(costs.router)
router.include_router(reports.router)
router.include_router(settings.router)
router.include_router(settings.public_router)
router.include_router(sync.router)
router.include_router(weingut.router)
