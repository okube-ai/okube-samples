-- ABAC building blocks that Terraform doesn't manage: the masking UDF and the
-- column tags. The policy itself (`mask_pii` in resources/schemas.yaml) is
-- deployed by Laktory once this has run.
-- Catalog `rbac_abac_demo` is hard-coded: change it here too if you change `catalog` in stack.yaml.
USE CATALOG rbac_abac_demo;

-- Masking function called by the ABAC policy for every column tagged `pii`
CREATE OR REPLACE FUNCTION governance.mask_pii(value STRING)
RETURNS STRING
COMMENT 'ABAC column mask: hides PII values'
RETURN '*** masked ***';

-- Governed tag `pii` (resources/tag-policies.yaml) on the customer PII columns
ALTER TABLE customers.customers ALTER COLUMN email_address SET TAGS ('pii' = 'email');
ALTER TABLE customers.customers ALTER COLUMN phone_number  SET TAGS ('pii' = 'phone');
ALTER TABLE customers.customers ALTER COLUMN address       SET TAGS ('pii' = 'address');
