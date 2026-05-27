from django.conf import settings
from django.http import JsonResponse


def index(request):
    return JsonResponse({
        "message": "Hello from Django on EKS via Argo CD!",
        "environment": settings.APP_ENVIRONMENT,
        "version": settings.APP_VERSION,
    })


def health(request):
    """Liveness probe."""
    return JsonResponse({"status": "ok"})


def ready(request):
    """Readiness probe."""
    return JsonResponse({"status": "ready"})
