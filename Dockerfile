# Kiro Gateway - Docker Image
# Uses uv for fast, reproducible builds

FROM python:3.12-slim

# Install uv
COPY --from=ghcr.io/astral-sh/uv:0.11.13 /uv /usr/local/bin/uv

# Set environment variables
ENV UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    UV_CACHE_DIR=/app/.uv-cache \
    UV_NO_CACHE=1

# Create non-root user for security
RUN groupadd -r kiro && useradd -r -g kiro -d /home/kiro kiro && mkdir -p /home/kiro && chown kiro:kiro /home/kiro

WORKDIR /app
RUN chown kiro:kiro /app

# Copy dependency files first (better layer caching)
COPY --chown=kiro:kiro pyproject.toml uv.lock ./

# Switch to non-root user before installing deps
USER kiro

# Install dependencies (runs as kiro, all cache/venv files owned by kiro)
RUN uv sync --frozen --no-dev --no-install-project

# Copy application code and config files
COPY --chown=kiro:kiro . .

# Install the project itself
RUN uv sync --frozen --no-dev

# Remove runtime files that should not be in image
RUN rm -f credentials.json state.json

# Create directory for debug logs
RUN mkdir -p debug_logs

EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD python -c "import httpx; httpx.get('http://localhost:8000/health', timeout=5)"

CMD ["uv", "run", "python", "main.py"]
