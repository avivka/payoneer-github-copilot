#!/bin/bash

export PAYO_TOKEN=<PAYO_PAT>
# PAT Should be classic and have manage_billing:copilot and read:enterprise scopes perms
export PAYO_ENT=payo

# Get the download URL from the API
PAYO_RESPONSE=$(curl -s -H "Authorization: Bearer $PAYO_TOKEN" -H "X-GitHub-Api-Version: 2022-11-28" https://api.github.com/enterprises/$PAYO_ENT/copilot/metrics/reports/users-28-day/latest)

# Extract the download_links URL (first one in the array)
PAYO_DOWNLOAD_URL=$(echo "$PAYO_RESPONSE" | python3 -c "import sys, json; data = json.load(sys.stdin); print(data['download_links'][0] if 'download_links' in data and len(data['download_links']) > 0 else '')")

if [ -n "$PAYO_DOWNLOAD_URL" ]; then
    echo "Downloading payo.json from $PAYO_DOWNLOAD_URL"
    curl -s -o payo.json "$PAYO_DOWNLOAD_URL"
    echo "Downloaded payo.json"
else
    echo "Error: Could not extract download URL from API response"
fi

# Process payo.json
python3 << 'EOF'
import json
import csv
from datetime import datetime

with open('payo.json', 'r') as f:
    records = [json.loads(line) for line in f]

user_data = {}
for record in records:
    user_login = record.get('user_login')
    if not user_login:
        continue
    
    latest_date = None
    if 'totals_by_ide' in record:
        for ide in record['totals_by_ide']:
            if 'last_known_plugin_version' in ide and 'sampled_at' in ide['last_known_plugin_version']:
                sampled_at = ide['last_known_plugin_version']['sampled_at']
                try:
                    date_obj = datetime.fromisoformat(sampled_at.replace('Z', '+00:00'))
                    if latest_date is None or date_obj > latest_date:
                        latest_date = date_obj
                except:
                    pass
    
    if user_login not in user_data or (latest_date and (user_data[user_login] is None or latest_date > user_data[user_login])):
        user_data[user_login] = latest_date

with open('users-uniq-payo.csv', 'w', newline='') as f:
    writer = csv.writer(f)
    writer.writerow(['user_login', 'latest_sampled_at'])
    for user_login, latest_date in sorted(user_data.items()):
        date_str = latest_date.isoformat() if latest_date else ''
        writer.writerow([user_login, date_str])
EOF

export PAYOGIT_TOKEN=<PAYOGIT_PAT>
#PAT should be classic and have manage_billing:copilot, read:org and read:enterprise scopes perms
export PAYOGIT_ORG=Payoneer-emu

# Get the download URL from the API
PAYOGIT_RESPONSE=$(curl -s -H "Authorization: Bearer $PAYOGIT_TOKEN" -H "X-GitHub-Api-Version: 2022-11-28" https://api.github.com/enterprises/$PAYOGIT_ORG/copilot/metrics/reports/users-28-day/latest)

# Extract the download_links URL (first one in the array)
PAYOGIT_DOWNLOAD_URL=$(echo "$PAYOGIT_RESPONSE" | python3 -c "import sys, json; data = json.load(sys.stdin); print(data['download_links'][0] if 'download_links' in data and len(data['download_links']) > 0 else '')")

if [ -n "$PAYOGIT_DOWNLOAD_URL" ]; then
    echo "Downloading payogit.json from $PAYOGIT_DOWNLOAD_URL"
    curl -s -o payogit.json "$PAYOGIT_DOWNLOAD_URL"
    echo "Downloaded payogit.json"
else
    echo "Error: Could not extract download URL from API response"
fi

# Process payogit.json
python3 << 'EOF'
import json
import csv
from datetime import datetime

with open('payogit.json', 'r') as f:
    records = [json.loads(line) for line in f]

user_data = {}
for record in records:
    user_login = record.get('user_login')
    if not user_login:
        continue
    
    latest_date = None
    if 'totals_by_ide' in record:
        for ide in record['totals_by_ide']:
            if 'last_known_plugin_version' in ide and 'sampled_at' in ide['last_known_plugin_version']:
                sampled_at = ide['last_known_plugin_version']['sampled_at']
                try:
                    date_obj = datetime.fromisoformat(sampled_at.replace('Z', '+00:00'))
                    if latest_date is None or date_obj > latest_date:
                        latest_date = date_obj
                except:
                    pass
    
    if user_login not in user_data or (latest_date and (user_data[user_login] is None or latest_date > user_data[user_login])):
        user_data[user_login] = latest_date

with open('users-uniq-payogit.csv', 'w', newline='') as f:
    writer = csv.writer(f)
    writer.writerow(['user_login', 'latest_sampled_at'])
    for user_login, latest_date in sorted(user_data.items()):
        date_str = latest_date.isoformat() if latest_date else ''
        writer.writerow([user_login, date_str])
EOF

# Combine both CSV files and keep only the latest entry for each user
python3 << 'EOF'
import csv
from datetime import datetime

users = {}

# Read payo CSV
with open('users-uniq-payo.csv', 'r') as f:
    reader = csv.DictReader(f)
    for row in reader:
        user_login = row['user_login']
        latest_sampled_at = row['latest_sampled_at']
        if latest_sampled_at:
            try:
                date_obj = datetime.fromisoformat(latest_sampled_at.replace('Z', '+00:00'))
                users[user_login] = date_obj
            except:
                pass

# Read payogit CSV
with open('users-uniq-payogit.csv', 'r') as f:
    reader = csv.DictReader(f)
    for row in reader:
        user_login = row['user_login']
        latest_sampled_at = row['latest_sampled_at']
        if latest_sampled_at:
            try:
                date_obj = datetime.fromisoformat(latest_sampled_at.replace('Z', '+00:00'))
                if user_login not in users or date_obj > users[user_login]:
                    users[user_login] = date_obj
            except:
                pass

# Write combined result
with open('users-combined-latest.csv', 'w', newline='') as f:
    writer = csv.writer(f)
    writer.writerow(['user_login', 'latest_sampled_at'])
    for user_login, date_obj in sorted(users.items()):
        writer.writerow([user_login, date_obj.isoformat()])

print(f"Combined CSV created with {len(users)} unique users")
EOF
