-- Run by job-rbac-abac-udf (resources/jobs.yaml). Catalog `rbac_abac_demo` is hard-coded:
-- change it here too if you change `catalog` in stack.yaml.
-- Masking function called by the ABAC policy (`mask_pii` in resources/schemas.yaml)
-- for every column tagged `pii`.
CREATE OR REPLACE FUNCTION rbac_abac_demo.governance.mask_pii(value STRING)
RETURNS STRING
COMMENT 'ABAC column mask: hides PII values'
RETURN '*** masked ***';
