FROM python:3.12-slim

# Need tailscale CLI inside the container to check status;
# package manager it for simplicity (small adds)
RUN apt-get update && \
    apt-get install -y --no-install-recommends curl && \
    curl -fsSL https://tailscale.com/install.sh | sh && \
    apt-get purge -y curl && \
    apt-get autoremove -y && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY main.py .
COPY ascii /app/ascii

ENV RACCOONNEST_ASCII_DIR=/app/ascii
EXPOSE 3050

# Use uvicorn directly (no reload in prod)
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "3050", "--proxy-headers"]
