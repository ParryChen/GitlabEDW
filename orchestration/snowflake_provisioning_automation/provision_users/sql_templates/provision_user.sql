-- assumes securityadmin role and admin warehouse are being used

SET username = (select upper(:username_str));
SET email = (select lower(:email_str));

CREATE USER :username_literal
  LOGIN_NAME = $email
  DISPLAY_NAME = $username
  EMAIL = $email
  DEFAULT_WAREHOUSE = 'DEV_XS'
  TYPE = 'PERSON';

CREATE ROLE :username_literal;

GRANT ROLE :username_literal TO ROLE "SYSADMIN";
GRANT ROLE :username_literal TO USER :username_literal;

ALTER USER :username_literal SET DEFAULT_ROLE = :username_literal;
