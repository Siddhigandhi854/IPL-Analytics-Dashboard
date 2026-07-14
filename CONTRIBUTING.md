# Contributing to IPL Analytics Dashboard 🏏

Thank you for your interest in contributing to the IPL Analytics Dashboard! We welcome contributions to improve the data cleaning pipeline, database queries, and Power BI dashboards.

## How to Contribute

### 1. Report Bugs or Request Features
*   Please search the existing issues before opening a new one.
*   If you find a new bug, please use our **Bug Report** template to provide detailed steps to reproduce it.

### 2. Submit Pull Requests
*   Fork the repository and create your branch from `main`.
*   If you've added code that should be tested, add tests.
*   Ensure the Python scripts run without errors and comply with PEP 8 standards.
*   Write clear, descriptive commit messages following the formatting guide:
    *   `feat: add new death overs DAX calculation`
    *   `fix: resolve KeyError in exploratory_analysis.py`
    *   `docs: update Power BI guide with window functions`
*   Open a PR against the `main` branch, filling out the Pull Request template.

## Code Style Guides
*   **Python**: Follow PEP 8 guidelines. Write clear docstrings for new functions.
*   **SQL**: Write keywords in UPPERCASE (e.g., `SELECT`, `FROM`, `JOIN`, `WHERE`). Use CTEs for readability instead of deeply nested subqueries.
*   **DAX**: Format calculations clearly with line breaks and descriptive variables where applicable.
