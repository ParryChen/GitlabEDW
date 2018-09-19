FROM python:3.7

COPY requirements.txt orchestrate/

RUN pip install -r orchestrate/requirements.txt

COPY . orchestrate/

CMD ["python3", "orchestrate/orchestrate/cli.py scheduler"]
