# syntax=docker/dockerfile:1
FROM python:3.14-slim AS builder

WORKDIR /app

# Install uv
COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /bin/

# Enable bytecode compilation for faster container startup
ENV UV_COMPILE_BYTECODE=1
ENV UV_LINK_MODE=copy

# Install dependencies into a virtual environment before copying source,
# so this layer is cached as long as pyproject.toml and uv.lock are unchanged.
COPY pyproject.toml uv.lock ./
RUN --mount=type=cache,target=/root/.cache/uv \
    uv sync --frozen --no-install-project --no-dev

# Copy application source and install the project itself
COPY . .
RUN --mount=type=cache,target=/root/.cache/uv \
    uv sync --frozen --no-dev


FROM python:3.14-slim AS runtime

WORKDIR /app

# Copy the pre-built virtual environment and source from the builder stage
COPY --from=builder /app /app

# Place the venv's bin directory first so installed scripts are found
ENV PATH="/app/.venv/bin:$PATH"

# Proxy listens on 8082 by default (configurable via PORT env var)
EXPOSE 8082

CMD ["free-claude-code"]
