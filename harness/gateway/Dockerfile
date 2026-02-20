FROM python:3.11-slim

WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements and install
COPY harness/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy source code
COPY harness/gateway/ /app/gateway/
COPY harness/design/ /app/design/

ENV PYTHONPATH=/app
ENV ZENOH_ROUTER=tcp/zenoh-router:7447

EXPOSE 8080

CMD ["python", "gateway/zenoh_web_gateway.py"]
