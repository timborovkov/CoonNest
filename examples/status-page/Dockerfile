FROM python:3.12-slim

WORKDIR /app

COPY examples/status-page/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY examples/status-page/main.py .
COPY ascii/raccoon.txt /app/ascii/raccoon.txt

USER 65534:65534
EXPOSE 3050
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "3050"]
