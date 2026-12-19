# Portfolio Backend API — small production image for the VPS (see deploy/README.md)
FROM python:3.13-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

WORKDIR /app

COPY requirements.txt .
RUN pip install -r requirements.txt

COPY . .

# Run as an unprivileged user; uploads dir is a mounted volume and must stay writable
RUN useradd --uid 10001 --no-create-home app \
    && mkdir -p static/img/uploads \
    && chown -R app:app static
USER app

EXPOSE 8000

# One worker keeps memory low. --proxy-headers makes the client IP come from nginx's
# X-Forwarded-For, so rate limiting (slowapi) is per visitor instead of per proxy.
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000", "--workers", "1", "--proxy-headers", "--forwarded-allow-ips", "*"]
