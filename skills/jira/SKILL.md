---
name: jira
description: Interact with PolyAI's Jira (poly-ai.atlassian.net). Use for creating tickets, searching issues, adding comments, viewing sprint/backlog, and linking PRs to tickets. Triggers on "jira", "create ticket", "jira ticket", "RL-", "search issues", "sprint", "backlog".
---

# Jira Integration

Access PolyAI's Jira at `poly-ai.atlassian.net` via REST API.

## Quick Reference

```bash
# Load credentials
source ~/.openclaw/workspace/skills/jira/.env

# Auth header (Basic auth with email:token)
AUTH=$(echo -n "$JIRA_USER_EMAIL:$JIRA_API_TOKEN" | base64)
```

## Common Operations

### Search Issues (JQL)

```bash
source ~/.openclaw/workspace/skills/jira/.env
AUTH=$(echo -n "$JIRA_USER_EMAIL:$JIRA_API_TOKEN" | base64)

# Search by JQL
curl -s -X GET "$JIRA_BASE_URL/rest/api/3/search?jql=assignee=currentUser()+AND+status!=Done&maxResults=10" \
  -H "Authorization: Basic $AUTH" \
  -H "Content-Type: application/json" | jq '.issues[] | {key, summary: .fields.summary, status: .fields.status.name}'
```

### Get Single Issue

```bash
curl -s -X GET "$JIRA_BASE_URL/rest/api/3/issue/RL-13922" \
  -H "Authorization: Basic $AUTH" \
  -H "Content-Type: application/json" | jq '{key, summary: .fields.summary, status: .fields.status.name, assignee: .fields.assignee.displayName, description: .fields.description}'
```

### Create Issue

```bash
curl -s -X POST "$JIRA_BASE_URL/rest/api/3/issue" \
  -H "Authorization: Basic $AUTH" \
  -H "Content-Type: application/json" \
  -d '{
    "fields": {
      "project": {"key": "RL"},
      "summary": "Issue title here",
      "description": {
        "type": "doc",
        "version": 1,
        "content": [{"type": "paragraph", "content": [{"type": "text", "text": "Description here"}]}]
      },
      "issuetype": {"name": "Task"}
    }
  }' | jq '{key, self}'
```

### Add Comment

```bash
curl -s -X POST "$JIRA_BASE_URL/rest/api/3/issue/RL-13922/comment" \
  -H "Authorization: Basic $AUTH" \
  -H "Content-Type: application/json" \
  -d '{
    "body": {
      "type": "doc",
      "version": 1,
      "content": [{"type": "paragraph", "content": [{"type": "text", "text": "Comment text here"}]}]
    }
  }' | jq '{id, created}'
```

### Transition Issue (change status)

```bash
# First, get available transitions
curl -s -X GET "$JIRA_BASE_URL/rest/api/3/issue/RL-13922/transitions" \
  -H "Authorization: Basic $AUTH" | jq '.transitions[] | {id, name}'

# Then transition (e.g., to "In Progress" with id "21")
curl -s -X POST "$JIRA_BASE_URL/rest/api/3/issue/RL-13922/transitions" \
  -H "Authorization: Basic $AUTH" \
  -H "Content-Type: application/json" \
  -d '{"transition": {"id": "21"}}'
```

### Assign Issue

```bash
curl -s -X PUT "$JIRA_BASE_URL/rest/api/3/issue/RL-13922/assignee" \
  -H "Authorization: Basic $AUTH" \
  -H "Content-Type: application/json" \
  -d '{"accountId": "557058:..."}'  # Get accountId from user search
```

## Useful JQL Queries

| Query | Description |
|-------|-------------|
| `assignee = currentUser() AND status != Done` | My open issues |
| `project = RL AND status = "In Progress"` | RL project in progress |
| `reporter = currentUser() ORDER BY created DESC` | Issues I created |
| `text ~ "apple maps" AND status != Done` | Search text in open issues |
| `created >= -7d AND project = RL` | RL issues from last 7 days |
| `sprint in openSprints()` | Current sprint issues |

## Projects

| Key | Name |
|-----|------|
| `RL` | Main project (RL-XXXXX tickets) |

## Issue Types

- Task
- Bug  
- Story
- Epic
- Sub-task

## Helper Script

For convenience, save this as `~/.openclaw/bin/jira`:

```bash
#!/bin/bash
source ~/.openclaw/workspace/skills/jira/.env
AUTH=$(echo -n "$JIRA_USER_EMAIL:$JIRA_API_TOKEN" | base64)

case "$1" in
  get)
    curl -s "$JIRA_BASE_URL/rest/api/3/issue/$2" -H "Authorization: Basic $AUTH" | jq '{key, summary: .fields.summary, status: .fields.status.name, assignee: .fields.assignee.displayName}'
    ;;
  search)
    curl -s "$JIRA_BASE_URL/rest/api/3/search?jql=$2&maxResults=${3:-10}" -H "Authorization: Basic $AUTH" | jq '.issues[] | {key, summary: .fields.summary, status: .fields.status.name}'
    ;;
  mine)
    curl -s "$JIRA_BASE_URL/rest/api/3/search?jql=assignee=currentUser()+AND+status!=Done&maxResults=20" -H "Authorization: Basic $AUTH" | jq '.issues[] | {key, summary: .fields.summary, status: .fields.status.name}'
    ;;
  *)
    echo "Usage: jira {get <KEY> | search <JQL> [limit] | mine}"
    ;;
esac
```

Make executable: `chmod +x ~/.openclaw/bin/jira`

## API Reference

Full docs: https://developer.atlassian.com/cloud/jira/platform/rest/v3/intro/
