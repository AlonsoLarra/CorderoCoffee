-- Intentionally left empty.
--
-- This migration used to create a test admin account with a hardcoded
-- password. It was removed for security; the account itself is deleted by
-- 202612160001_security_hardening.sql. The file is kept (empty) so the
-- migration history stays in step with databases that already ran it.
--
-- For e2e tests, create a test admin outside git and pass its login through
-- the TEST_ADMIN_EMAIL and TEST_ADMIN_PASSWORD environment variables.
select 1;
