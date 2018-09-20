FROM python:3.7

ENV ORCHESTRATOR_MODE=live

COPY requirements.txt orchestrate/

RUN pip install -r orchestrate/requirements.txt

COPY . orchestrate/

