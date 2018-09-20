.PHONY: test test-quick

test:
	@echo "Full test run starting..."
	@time docker-compose run -e PYTHONPATH=/orchestrate/orchestrate orchestrator pytest /orchestrate -vv

test-quick:
	@echo "Running non-integration tests..."
	@time docker-compose run -e PYTHONPATH=/orchestrate/orchestrate orchestrator \
		pytest /orchestrate/tests/test_ci_response_helpers.py \
					 /orchestrate/tests/test_config_reader.py \
