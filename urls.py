from django.urls import path
from hello import views

urlpatterns = [
    path("", views.index, name="index"),
    path("health/", views.health, name="health"),
    path("ready/", views.ready, name="ready"),
]
