FROM python:3.13.18-slim-bookworm AS build
COPY --from=ghcr.io/astral-sh/uv:0.13.15 /uv /usr/local/bin/uv
WORKDIR /lab
ENV UV_PROJECT_ENVIRONMENT=/opt/env
COPY pyproject.toml uv.lock ./
RUN uv sync --frozen --no-dev --no-install-project

FROM postgres:19.0-bookworm
COPY --from=build /usr/local/ /usr/local/
COPY --from=build /opt/env/ /opt/env/
RUN ldconfig
ENV PATH="/opt/env/bin:$PATH" PYTHONDONTWRITEBYTECODE=1
WORKDIR /lab
COPY market.py pyproject.toml roles.sql seed.sql ./
COPY migrations migrations
COPY queries queries
COPY scripts scripts
COPY tests tests
ENTRYPOINT ["python"]
CMD ["market.py","seed"]
