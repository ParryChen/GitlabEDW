# Configure the scheduler here, it will then be imported into the orchestrator.
from os import getenv

from apscheduler.schedulers.asyncio import AsyncIOScheduler
from apscheduler.jobstores.sqlalchemy import SQLAlchemyJobStore
from pytz import utc


# Initial Configuration of the Scheduler
jobstores = {
        # default to sqlite if no other job store is specified
        'default': SQLAlchemyJobStore(
                        url=getenv('SCHED_CONN_STRING', 'sqlite:///jobs.sqlite'),
                        tablename='orchestrator_jobs',
                        tableschema='public')
}
job_defaults = {
    'max_instances': getenv('SCHED_MAX_INSTANCES', 10),
    'coalesce': False,
    'trigger': 'cron',
    'replace_existing': True,
}
scheduler = AsyncIOScheduler()
scheduler.configure(jobstores=jobstores, job_defaults=job_defaults, timezone=utc)
