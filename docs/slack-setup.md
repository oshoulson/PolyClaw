# Slack App Setup

OpenClaw needs its own Slack app to connect to your workspace. This takes about 5 minutes.

## Step 1: Create the App

1. Go to https://api.slack.com/apps
2. Click **"Create New App"** → **"From scratch"**
3. Name it something personal (e.g. `Turgon`, `Polyver`, your AI's name)
4. Select the **PolyAI** workspace
5. Click **Create App**

## Step 2: Enable Socket Mode

1. Go to **Socket Mode** (left sidebar)
2. Toggle **Enable Socket Mode** → ON
3. Give the token a name (e.g. `socket-token`)
4. Copy the **App-Level Token** (starts with `xapp-`) — save this

## Step 3: Set Bot Permissions

1. Go to **OAuth & Permissions** (left sidebar)
2. Under **Bot Token Scopes**, add:
   - `channels:history`
   - `channels:read`
   - `chat:write`
   - `groups:history`
   - `groups:read`
   - `im:history`
   - `im:read`
   - `im:write`
   - `mpim:history`
   - `reactions:write`
   - `users:read`

## Step 4: Enable Event Subscriptions

1. Go to **Event Subscriptions**
2. Toggle **Enable Events** → ON
3. Under **Subscribe to bot events**, add:
   - `message.channels`
   - `message.groups`
   - `message.im`
   - `message.mpim`
   - `app_mention`

## Step 5: Install to Workspace

1. Go to **Install App** (left sidebar)
2. Click **Install to Workspace**
3. Authorise the permissions
4. Copy the **Bot User OAuth Token** (starts with `xoxb-`) — save this

## Step 6: Configure OpenClaw

```bash
openclaw channel add slack
# Enter your Bot Token (xoxb-...) and App Token (xapp-...) when prompted
```

## Step 7: Invite to Channels

In Slack, invite your bot to channels where you want it to participate:
```
/invite @YourBotName
```

---

That's it. Your AI is now live in Slack.
