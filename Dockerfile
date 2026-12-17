FROM python:3.13-slim AS Builder

COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /bin/

WORKDIR /app


COPY zensical.toml .
COPY docs/ ./docs/
COPY pyproject.toml uv.lock ./

RUN uv sync --locked --no-dev --no-install-project
RUN uv run --no-sync zensical build

FROM nginx:alpine

COPY --from=builder /app/site/ /usr/share/nginx/html/

EXPOSE 80
EXPOSE 443

