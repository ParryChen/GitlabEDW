### Tools & Access

Goal: To help bring you, our new data analyst, up to speed in the GitLab data team's analytics stack as efficiently as possible, without sacrificing quality for speed. 


- [ ] Manager: Add to Analytics API user.
- [ ] Manager: Add to Stitch. 
- [ ] Manager: Add Developer access to Looker.
- [ ] Manager: Add to Snowflake. 

- [ ] New Hire: Read the following pages of the handbook in their entirety. 
   - [ ] Data & Analytics: https://about.gitlab.com/handbook/business-ops/data-and-analytics/index.html
   - [ ] Business Operations: https://about.gitlab.com/handbook/business-ops/
   - [ ] Data Quality Process: https://about.gitlab.com/handbook/business-ops/data-quality-process/

Our data stack looks roughly like this:
<img src = "https://cdn-images-1.medium.com/max/2000/1*BogoeTTK1OXFU1hPfUyCFw.png">

As you read in the handbook, we currently use Stitch and Meltano for extracting data from its raw sources and loading it into our Snowflake data warehouse. We use open source dbt (more on this in a moment) as our transformation tool and Looker as our business intelligence/data visualization tool. The bulk of your projects and tasks will be in dbt and Looker, so we will spend a lot of time familiarizing yourself with those tools and then dig into specific data sources. 

- [ ] Download a SQL development tool such as [PGAdmin](https://www.pgadmin.org/).
- [ ] Familiarize yourself with the [Meltano project](https://gitlab.com/meltano/meltano), especially the [elt folder](https://gitlab.com/meltano/meltano/tree/master/elt)
- [ ] Familiarize yourself with the [ELT container for Meltano](https://gitlab.com/meltano/meltano-elt/)
- [ ] Familiarize yourself with [dbt](https://www.getdbt.com/), which we use for transformations in the data warehouse, as it gives us a way to source control the SQL. 
  - [ ] [This article](https://blog.fishtownanalytics.com/what-e actly-is-dbt-47ba57309068) talks about the what/why.
  - [ ] [This tutorial](https://docs.getdbt.com/docs/introduction) should help get you up and running.
  - [ ] [Official Reference](https://docs.getdbt.com/reference)
- [ ] Get setup with Python 3.5.3 and [pipenv](https://docs.pipenv.org/) locally
- [ ] Familiarize yourself with GitLab CI https://docs.gitlab.com/ee/ci/quick_start/ and our running pipelines
- [ ] Make an account on training.looker.com


## Salesforce 
- [ ] Become familiar with Salesforce using [Trailhead](https://trailhead.salesforce.com/)  
  - [ ] If you are new to Salesforce or CRMs in general, start with [Intro to CRM Basics](https://trailhead.salesforce.com/trails/getting_started_crm_basics).
  - [ ] If you have not used Salesforce before, take this [intro to the platform](https://trailhead.salesforce.com/trails/force_com_admin_beginner/modules/starting_force_com)
  - [ ] To familiarize yourself with the Salesforce data model, take [Data Modeling](https://trailhead.salesforce.com/trails/force_com_admin_beginner/modules/data_modeling)
  - [ ] You can review the general data model in [ths reference](https://developer.salesforce.com/docs/atlas.en-us.api.meta/api/data_model.htm). Pay particular attention to the [Sales Objects](https://developer.salesforce.com/docs/atlas.en-us.api.meta/api/sforce_api_erd_majors.htm)
  - [ ] To familiarize yourself with the Salesforce APIs, take [Intro to SFDC APIs](https://trailhead.salesforce.com/trails/force_com_dev_intermediate/modules/api_basics)

## Zuora
- [ ] Become familiar with Zuora
  - [ ] Watch Brian e plain Zuora to Taylor [GDrive Link](https://drive.google.com/open?id=1fCr48jZbPiW0ViGr-6rZ VVdBpKIoopg)
  - [ ] [Zuora documentation](https://knowledgecenter.zuora.com/)
  - [ ] [Data Model from Zuora for Salesforce](https://knowledgecenter.zuora.com/CA_Commerce/A_Zuora_CPQ/A2_Zuora4Salesforce_Object_Model)
  - [ ] [Data Model inside Zuora](https://knowledgecenter.zuora.com/BB_Introducing_Z_Business/D_Zuora_Business_Objects_Relationship)
  - [ ] [Definitions of Objects](https://knowledgecenter.zuora.com/CD_Reporting/D_Data_Sources_and_E ports/AB_Data_Source_Availability)


### Metrics and Methods

- [ ] Read through [SaaS Metrics 2.0](http://www.forentrepreneurs.com/saas-metrics-2/) to get a good understanding of general SaaS metrics.
- [ ] Familiarize yourself with the [GitLab Metrics Sheet](https://docs.google.com/spreadsheets/d/1njA1HIWA4 Yhizy6LmfoIzWqnMV8g8wG0W0KB p7PgQ/edit?usp=sharing) which contains most of the key metrics we use at GitLab and the [definitions of these metrics](https://about.gitlab.com/handbook/finance/operating-metrics/).
