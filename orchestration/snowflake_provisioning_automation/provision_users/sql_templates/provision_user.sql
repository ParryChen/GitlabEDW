-- assumes securityadmin role and admin warehouse are being used

CREATE USER :username_literal
  LOGIN_NAME = :email_str
  DISPLAY_NAME = :username_str
  EMAIL = :email_str
  DEFAULT_WAREHOUSE = 'DEV_XS'
  TYPE = 'PERSON';

CREATE ROLE :username_literal;

GRANT ROLE :username_literal TO ROLE "SYSADMIN";
GRANT ROLE :username_literal TO USER :username_literal;

ALTER USER :username_literal SET DEFAULT_ROLE = :username_literal;
