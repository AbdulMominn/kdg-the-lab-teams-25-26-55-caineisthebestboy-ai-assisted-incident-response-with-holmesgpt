FROM python:3.11-slim

WORKDIR /app

COPY requirements.txt .
COPY adapter.py .

RUN pip install -r requirements.txt

EXPOSE 8080

CMD ["python","adapter.py"]