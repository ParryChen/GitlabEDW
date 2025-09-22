# WARP.md

This file provides guidance to WARP (warp.dev) when working with code in this repository.

## Architecture Overview

This is GitLab's analytics repository, implementing a modern data warehouse architecture with the following key layers:

### ELT Pipeline Structure
- **Extract**: Data extraction utilities and configurations (primarily through orchestrated pipelines)
- **Load**: Loading utilities and ad-hoc scripts for data ingestion  
- **Transform**: dbt-based data transformation layer using Snowflake as the warehouse

### Data Architecture Layers
The repository follows a dimensional modeling approach with clear separation:

- **Sources**: Raw data ingestion from various systems (Snowflake, GitLab.com, SFDC, Zuora, etc.)
- **Common Prep**: Preparation layer for data cleaning and initial transformations
- **Common**: Shared dimensional models and facts
- **Common Mart**: Business-ready data models organized by domain (Sales, Marketing, Finance, Product, etc.)
- **Workspaces**: Team-specific models and analyses that require less stringent review

### Key Technologies
- **dbt**: Primary transformation tool for the data warehouse layer
- **Snowflake**: Cloud data warehouse platform
- **Airflow**: Workflow orchestration (containerized via Docker)
- **Poetry**: Python dependency management
- **Docker**: Containerization for development and deployment

## Development Commands

### Initial Setup
```bash
# Install Python dependencies
make prepare-python

# Set up dbt environment (installs Poetry 1.5.1 and dbt dependencies)
make prepare-dbt

# Alternative if you encounter permission issues
make prepare-dbt-fix
```

### dbt Development
```bash
# Enter dbt shell environment
make run-dbt

# Install/update dbt dependencies only
make dbt-deps

# Generate and serve dbt documentation
make run-dbt-docs

# Clone specific models for local development
make clone-dbt-select-local-user DBT_MODELS="model_name"
make clone-dbt-select-local-branch DBT_MODELS="model_name"

# Clean dbt environment
make clean-dbt
```

### Airflow Development
```bash
# Initialize Airflow (required for fresh DB)
make init-airflow

# Start Airflow webserver (accessible at localhost:8080)
make airflow

# Note: GIT_BRANCH environment variable must not be "master"
```

### Code Quality & Testing
```bash
# Run all Python quality checks (comprehensive)
make python_code_quality

# Individual quality checks
make black          # Code formatting
make flake8         # Style guide enforcement
make mypy           # Type checking (extract/ directory)
make pylint         # Code analysis (extract/ directory)
make complexity     # Cyclomatic complexity (Xenon)
make vulture        # Dead code detection
make pytest         # Run all tests

# YAML linting (specify file)
make yq-lint YAML=path/to/file.yaml
```

### Docker Operations
```bash
# Access data-image for testing
make data-image

# Update all container images
make update-containers

# Clean up Docker resources (WARNING: deletes DB volume)
make cleanup
```

## dbt Model Organization

### Schema Structure
Models are organized into schemas that reflect the data architecture:
- `sources`: Raw data source definitions
- `legacy`: Legacy staging layer (being phased out)
- `common_prep`: Data preparation and cleaning
- `common`: Shared dimensional models
- `common_mart_*`: Domain-specific business marts (product, sales, finance, etc.)
- `workspace_*`: Team-specific workspace models
- `restricted_safe_*`: Models with additional access controls

### Model Types and Materialization
- **Sources**: Views to raw data (materialized as tables for performance)
- **Prep Models**: Tables for prepared data
- **Marts**: Tables for business-ready data models  
- **Workspace Models**: Variable materialization based on use case

### Key Model Patterns
- Use of `simple_cte()` macro for consistent CTE organization
- `dbt_audit()` macro for model lineage tracking
- Incremental models for large datasets with `unique_key` configuration
- Dimensional modeling with separate fact and dimension tables

## Environment Configuration

The repository uses environment variables for different deployment contexts:
- `SNOWFLAKE_*`: Database connection and configuration
- `DATA_*_BRANCH`: Branch-specific configurations for different environments
- Warehouse sizing controlled via `generate_warehouse_name()` macro

## Development Workflow

### Branch Strategy
- Cannot run Airflow on `master` branch (safety protection)
- Use feature branches for development
- Workspace models have relaxed review requirements

### Testing Strategy
- dbt data tests defined in `schema.yml` files
- Python unit tests using pytest
- Integration tests via CI/CD pipelines
- Data quality tests in dedicated models

### Workspace Development
Workspace models in `/transform/snowflake-dbt/models/workspace_*` directories:
- Require minimal Data team review  
- Must validate no sensitive data exposure
- Updates to `dbt_project.yml` may be needed for new schemas
- Consider CODEOWNERS for specific workspace areas

## Key Files and Directories

- `transform/snowflake-dbt/`: Main dbt project
- `orchestration/`: Python utilities for data operations and Snowflake management
- `extract/`: Data extraction configurations
- `admin/`: Setup and maintenance scripts
- `Makefile`: Central command interface
- `pyproject.toml`: Python dependency management
- `docker-compose.yml`: Local development environment
