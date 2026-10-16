# HomeSync backend

Firebase provides the hosted backend. This folder contains the rules and indexes
we will version alongside the mobile frontend. There is no Express or Python
server to run, and there is no separate backend npm install at this stage.

The supplied rules deny all reads and writes until we implement and test
household membership. Login, data storage, photos, and notifications are not yet
connected. Do not switch to public access rules to bypass an error.

Later, Cloud Functions can handle trusted invite-code joins and notification
sending. Initialize those separately when that feature is ready. Server code
and service account credentials must never be placed in the mobile app.

For initial Firebase connection, follow ../docs/MAC_SETUP.md. No cloud resources
or billing plans have been created by this starter.
