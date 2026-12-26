<skill name="project" mention="@{project}">
<!-- Your project's own coding standards. Agents read this before they write code.
     Keep it under about 60 short lines. ACP updates never change agent/skills/project.md.
     Replace every TODO, or delete the line. /acp-init can propose rules from your code. -->

<rules>
- TODO: language and framework versions, and the formatter or linter everyone uses
- TODO: where code belongs, for example screens, business logic, database access
- TODO: how to name files, functions and tests
- TODO: how errors are handled and shown to the user
- TODO: which libraries to use for dates, money, requests and forms
</rules>

<tests>
- TODO: the command that runs the tests
- TODO: what always needs a test
- A bug fix starts with a test that fails without the fix
</tests>

<high_risk>
- TODO: areas where a mistake is expensive, for example payments, login, personal data, and who approves changes there
</high_risk>

<anti_patterns>
- TODO: what must never happen in this codebase
- Never put passwords, keys or customer data in code, tests or notes
</anti_patterns>
</skill>
