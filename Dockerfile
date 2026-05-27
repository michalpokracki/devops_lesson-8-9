FROM python:3.12-slim AS base

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

WORKDIR /app

# Najpierw requirements – lepsze cache'owanie warstw
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Reszta źródeł
COPY . .

# Zbierz pliki statyczne (whitenoise je serwuje)
RUN python manage.py collectstatic --noinput || true

# Nieuprzywilejowany użytkownik
RUN useradd --create-home --shell /bin/bash appuser && chown -R appuser:appuser /app
USER appuser

EXPOSE 8000

CMD ["gunicorn", "djangoapp.wsgi:application", \
     "--bind", "0.0.0.0:8000", \
     "--workers", "2", \
     "--access-logfile", "-", \
     "--error-logfile", "-"]
