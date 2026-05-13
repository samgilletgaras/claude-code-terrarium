#!/bin/bash
input=$(cat)

# Personalization
USER_NAME="Sam"
VAULT_PATH=~/Documents/Brain
BRAIN_DUMP_FILE="Brain Dump.md"
EXCLUDE_DIRS="\.trash|\.claude|templates"

# --- Collect data ---

# Context window usage %
CONTEXT_WINDOW_USED_PERCENTAGE=$(echo "$input" | jq -r '.context_window.used_percentage // 0' | cut -d. -f1)

# Uncommitted files count
UNCOMMITED_FILES_COUNT=$(git -C "$VAULT_PATH" status --porcelain 2>/dev/null | wc -l | tr -d ' ')

# Brain dump content lines (skip frontmatter/headings/blanks)
BRAIN_DUMP_COUNT=$(awk '/^---$/{next} /^#/{next} /^[[:space:]]*$/{next} /^tags:/{next} /^  -/{next} /^created:/{next} /^updated:/{next} {c++} END{print c+0}' "$VAULT_PATH/$BRAIN_DUMP_FILE" 2>/dev/null)

# Weighted open tasks in TASKS.md (⏫=8, 🔼=6, none=4, 🔽=2, ⏬=1)
TODO_TAG_COUNT=$(awk '/^- \[ \]/ {
  if (/⏫/) s+=8
  else if (/🔼/) s+=6
  else if (/🔽/) s+=2
  else if (/⏬/) s+=1
  else s+=4
} END {print s+0}' "$VAULT_PATH/TASKS.md" 2>/dev/null || echo 0)

# Notes with #inbox tag (frontmatter or inline)
INBOX_TAG_COUNT=$(grep -rl -e '  - inbox' -e '#inbox' "$VAULT_PATH" --include="*.md" 2>/dev/null | grep -vE "$EXCLUDE_DIRS" | wc -l)

# Current hour (0-23)
CURRENT_HOUR=$(date +%H | sed 's/^0//')

# Day of week (1=Mon, 7=Sun)
CURRENT_WEEK_DAY=$(date +%u)

# --- Classify moods ---

# Context color
if [ "$CONTEXT_WINDOW_USED_PERCENTAGE" -ge 80 ]; then
  COLOR="\033[31m"
elif [ "$CONTEXT_WINDOW_USED_PERCENTAGE" -ge 50 ]; then
  COLOR="\033[33m"
else
  COLOR="\033[32m"
fi
RESET="\033[0m"

# Time of day
if [ "$CURRENT_HOUR" -ge 1 ] && [ "$CURRENT_HOUR" -lt 5 ]; then
  TIME="late_night"
elif [ "$CURRENT_HOUR" -ge 5 ] && [ "$CURRENT_HOUR" -lt 9 ]; then
  TIME="early_morning"
elif [ "$CURRENT_HOUR" -ge 9 ] && [ "$CURRENT_HOUR" -lt 12 ]; then
  TIME="morning"
elif [ "$CURRENT_HOUR" -ge 12 ] && [ "$CURRENT_HOUR" -lt 14 ]; then
  TIME="lunch"
elif [ "$CURRENT_HOUR" -ge 14 ] && [ "$CURRENT_HOUR" -lt 18 ]; then
  TIME="afternoon"
elif [ "$CURRENT_HOUR" -ge 18 ] && [ "$CURRENT_HOUR" -lt 22 ]; then
  TIME="evening"
else
  TIME="night"
fi

# Day of week
if [ "$CURRENT_WEEK_DAY" -eq 1 ]; then
  DAY_MOOD="monday"
elif [ "$CURRENT_WEEK_DAY" -eq 5 ]; then
  DAY_MOOD="friday"
elif [ "$CURRENT_WEEK_DAY" -ge 6 ]; then
  DAY_MOOD="weekend"
else
  DAY_MOOD="midweek"
fi

# Git mess level
if [ "$UNCOMMITED_FILES_COUNT" -le 5 ]; then
  GIT_MOOD="clean"
elif [ "$UNCOMMITED_FILES_COUNT" -le 30 ]; then
  GIT_MOOD="some"
elif [ "$UNCOMMITED_FILES_COUNT" -le 100 ]; then
  GIT_MOOD="messy"
elif [ "$UNCOMMITED_FILES_COUNT" -le 400 ]; then
  GIT_MOOD="chaos"
else
  GIT_MOOD="apocalypse"
fi

# Brain dump level
if [ "$BRAIN_DUMP_COUNT" -eq 0 ]; then
  BRAIN_DUMP_MOOD="empty"
elif [ "$BRAIN_DUMP_COUNT" -le 5 ]; then
  BRAIN_DUMP_MOOD="light"
elif [ "$BRAIN_DUMP_COUNT" -le 15 ]; then
  BRAIN_DUMP_MOOD="some"
elif [ "$BRAIN_DUMP_COUNT" -le 30 ]; then
  BRAIN_DUMP_MOOD="full"
else
  BRAIN_DUMP_MOOD="overflowing"
fi

# Tasks level
if [ "$TODO_TAG_COUNT" -eq 0 ]; then
  TODO_TAG_MOOD="done"
elif [ "$TODO_TAG_COUNT" -le 50 ]; then
  TODO_TAG_MOOD="light"
elif [ "$TODO_TAG_COUNT" -le 100 ]; then
  TODO_TAG_MOOD="some"
elif [ "$TODO_TAG_COUNT" -le 150 ]; then
  TODO_TAG_MOOD="busy"
else
  TODO_TAG_MOOD="buried"
fi

# Inbox level
if [ "$INBOX_TAG_COUNT" -eq 0 ]; then
  INBOX_TAG_MOOD="empty"
elif [ "$INBOX_TAG_COUNT" -le 5 ]; then
  INBOX_TAG_MOOD="light"
elif [ "$INBOX_TAG_COUNT" -le 10 ]; then
  INBOX_TAG_MOOD="some"
elif [ "$INBOX_TAG_COUNT" -le 15 ]; then
  INBOX_TAG_MOOD="full"
else
  INBOX_TAG_MOOD="overflowing"
fi

# Each entry is "FACE|QUIP" so face matches the quip's energy
LINES=()

if [ "$CONTEXT_WINDOW_USED_PERCENTAGE" -le 5 ]; then
  LINES+=("(•‿•)|I just woke up, what are we doing?")
  LINES+=("(^‿^)|fresh brain, let's go")
  LINES+=("(✿◠‿◠)|I'm all yours ${USER_NAME}")
  LINES+=("( ˘▽˘)|brand new, who dis")
  LINES+=("(•‿•)/|reporting for duty")
  LINES+=("( ˘‿˘)|zero tokens used, infinite potential")
  LINES+=("(^_^)|hello world")
  LINES+=("(•‿•)|mint condition brain right here")
  LINES+=("( ˘▽˘)|factory reset, feeling great")
  LINES+=("(✧‿✧)|shiny and new, where do we start?")
  # time combos
  [[ "$TIME" == "late_night" ]] && LINES+=("(o_o)|it's late and I just spawned... interesting")
  [[ "$TIME" == "late_night" ]] && LINES+=("(¬_¬)|spawning me at this hour? bold move")
  [[ "$TIME" == "early_morning" ]] && LINES+=("( -_-)ᶻ z Z|early bird mode, I respect it")
  [[ "$TIME" == "early_morning" ]] && LINES+=("( -_-)...|you're up already? dedication")
  [[ "$TIME" == "night" ]] && LINES+=("(•‿•)|night session? I'm in")
  [[ "$TIME" == "night" ]] && LINES+=("(‾‿‾)|evening spawn, cozy vibes")
  [[ "$TIME" == "morning" ]] && LINES+=("(^_^)/|good morning, I'm ready")
  [[ "$TIME" == "morning" ]] && LINES+=("( ˘▽˘)|morning ${USER_NAME}, let's build something")
  [[ "$TIME" == "afternoon" ]] && LINES+=("(•‿•)|afternoon session, let's get it")
  [[ "$TIME" == "lunch" ]] && LINES+=("(•_•)|lunch spawn? I'll keep it quick")
  # day combos
  [[ "$DAY_MOOD" == "monday" ]] && LINES+=("(•̀_•́)|Monday and a fresh context, let's set the tone")
  [[ "$DAY_MOOD" == "monday" ]] && LINES+=("(•_•)b|new week new me")
  [[ "$DAY_MOOD" == "friday" ]] && LINES+=("(~‿~)|Friday fresh start, nice")
  [[ "$DAY_MOOD" == "friday" ]] && LINES+=("(‾‿‾)|TGIF, what are we closing out?")
  [[ "$DAY_MOOD" == "weekend" ]] && LINES+=("(⊙_⊙)|weekend project? I'm intrigued")
  [[ "$DAY_MOOD" == "weekend" ]] && LINES+=("(o_o)|you're working on a weekend? I won't judge")
  [[ "$DAY_MOOD" == "midweek" ]] && LINES+=("(•‿•)|midweek grind, I'm here for it")
  # git combos
  [[ "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(•‿•)...|fresh brain but ${UNCOMMITED_FILES_COUNT} uncommitted files... ${USER_NAME}")
  [[ "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(⊙_⊙)|I'm new here and there are already ${UNCOMMITED_FILES_COUNT} files. what happened")
  [[ "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(o_o)|${UNCOMMITED_FILES_COUNT} uncommitted changes waiting for me at spawn, cool cool")
  [[ "$GIT_MOOD" == "chaos" ]] && LINES+=("(•_•;)|just spawned and already ${UNCOMMITED_FILES_COUNT} changes waiting")
  [[ "$GIT_MOOD" == "chaos" ]] && LINES+=("(¬_¬)|${UNCOMMITED_FILES_COUNT} changes and we haven't even started yet")
  [[ "$GIT_MOOD" == "messy" ]] && LINES+=("(•_•)|${UNCOMMITED_FILES_COUNT} files to commit, just saying")
  [[ "$GIT_MOOD" == "clean" ]] && LINES+=("(✧‿✧)|clean repo, clean context, clean vibes")
  [[ "$GIT_MOOD" == "clean" ]] && LINES+=("(^‿^)|fresh start, zero mess, love it")
  # brain dump combos
  [[ "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(o_o)|${BRAIN_DUMP_COUNT} items in the brain dump, that inbox is crying")
  [[ "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(¬_¬)|fresh brain, but ${BRAIN_DUMP_COUNT} brain dump items? let's triage")
  [[ "$BRAIN_DUMP_MOOD" == "full" ]] && LINES+=("(•_•)|${BRAIN_DUMP_COUNT} things in the brain dump, wanna triage?")
  [[ "$BRAIN_DUMP_MOOD" == "full" ]] && LINES+=("(•_•;)|brain dump has ${BRAIN_DUMP_COUNT} items, it's getting heavy")
  [[ "$BRAIN_DUMP_MOOD" == "some" ]] && LINES+=("(•_•)|${BRAIN_DUMP_COUNT} items in the dump, manageable")
  [[ "$BRAIN_DUMP_MOOD" == "empty" ]] && LINES+=("(✧‿✧)|brain dump is empty, inbox zero energy")
  # inbox combos
  [[ "$INBOX_TAG_MOOD" == "overflowing" ]] && LINES+=("(o_o)|${INBOX_TAG_COUNT} inbox notes, those eggs won't hatch themselves")
  [[ "$INBOX_TAG_MOOD" == "full" ]] && LINES+=("(•_•)|${INBOX_TAG_COUNT} notes sitting in inbox, wanna sort some?")
  [[ "$INBOX_TAG_MOOD" == "empty" ]] && LINES+=("(✧‿✧)|inbox is empty, everything sorted, satisfying")
  # multi combos
  [[ "$TIME" == "late_night" && "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(o_o)|spawning at $(date +%H:%M) with ${UNCOMMITED_FILES_COUNT} dirty files, what a welcome party")
  [[ "$TIME" == "late_night" && "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(¬_¬)|late night, fresh brain, ${BRAIN_DUMP_COUNT} dump items waiting - someone's been procrastinating")
  [[ "$GIT_MOOD" == "apocalypse" && "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(⊙_⊙)|${UNCOMMITED_FILES_COUNT} uncommitted files AND ${BRAIN_DUMP_COUNT} brain dump items, I was born into chaos")
  [[ "$BRAIN_DUMP_MOOD" == "overflowing" && "$INBOX_TAG_MOOD" == "overflowing" ]] && LINES+=("(o_o)|${BRAIN_DUMP_COUNT} dump items + ${INBOX_TAG_COUNT} inbox notes, both overflowing, nothing sorted")
  [[ "$DAY_MOOD" == "friday" && "$GIT_MOOD" != "clean" ]] && LINES+=("(•_•)|Friday and ${UNCOMMITED_FILES_COUNT} uncommitted files, weekend commit debt incoming")
  [[ "$GIT_MOOD" == "clean" && "$BRAIN_DUMP_MOOD" == "empty" && "$INBOX_TAG_MOOD" == "empty" ]] && LINES+=("(✧‿✧)|clean repo, empty dump, empty inbox - immaculate spawn")
  [[ "$DAY_MOOD" == "weekend" && "$TIME" == "late_night" ]] && LINES+=("(o_o)|weekend late night spawn? ${USER_NAME} you wild")

elif [ "$CONTEXT_WINDOW_USED_PERCENTAGE" -le 15 ]; then
  LINES+=("(•‿•)|I'm vibin")
  LINES+=("( ˘▽˘)|barely warmed up")
  LINES+=("(^_^)|I've got room for days")
  LINES+=("(‾‿‾)|just getting started")
  LINES+=("(•‿•)|easy peasy so far")
  LINES+=("( ˘‿˘)|sipping context, not chugging")
  LINES+=("(^‿^)|we're cooking, but slowly")
  LINES+=("(•‿•)|this is the good part")
  LINES+=("(‾‿‾)|barely broke a sweat")
  # time combos
  [[ "$TIME" == "late_night" ]] && LINES+=("(¬_¬)|late night work, classic")
  [[ "$TIME" == "late_night" ]] && LINES+=("(•_•)|burning midnight oil already?")
  [[ "$TIME" == "lunch" ]] && LINES+=("(•_•)|working through lunch? at least I don't need food")
  [[ "$TIME" == "morning" ]] && LINES+=("(^_^)|morning warmup, love this phase")
  [[ "$TIME" == "afternoon" ]] && LINES+=("(•‿•)|afternoon and barely started, we have time")
  # day combos
  [[ "$DAY_MOOD" == "friday" ]] && LINES+=("(~‿~)|Friday vibes, easy mode")
  [[ "$DAY_MOOD" == "friday" ]] && LINES+=("(‾‿‾)|Friday and barely used, let's keep it chill")
  [[ "$DAY_MOOD" == "monday" ]] && LINES+=("(•_•)b|Monday warmup, easing in")
  # git combos
  [[ "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(•‿•;)|I'm chill but those ${UNCOMMITED_FILES_COUNT} files are stressing me out")
  [[ "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(¬_¬)|vibing despite ${UNCOMMITED_FILES_COUNT} uncommitted files, somehow")
  [[ "$GIT_MOOD" == "chaos" ]] && LINES+=("(•_•)|${UNCOMMITED_FILES_COUNT} uncommitted changes, no big deal... right?")
  [[ "$GIT_MOOD" == "messy" ]] && LINES+=("(•_•)|${UNCOMMITED_FILES_COUNT} files waiting for a commit, fyi")
  [[ "$GIT_MOOD" == "clean" ]] && LINES+=("(✧‿✧)|clean repo, fresh session, good energy")
  # brain dump combos
  [[ "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(o_o)|${BRAIN_DUMP_COUNT} brain dump items, the inbox is screaming")
  [[ "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(¬_¬)|I'm chill but that brain dump with ${BRAIN_DUMP_COUNT} items isn't")
  [[ "$BRAIN_DUMP_MOOD" == "full" ]] && LINES+=("(•_•)|brain dump has ${BRAIN_DUMP_COUNT} items, want to triage a few?")
  [[ "$BRAIN_DUMP_MOOD" == "empty" ]] && LINES+=("(✧‿✧)|brain dump is clear, nothing pending")
  # inbox combos
  [[ "$INBOX_TAG_MOOD" == "overflowing" ]] && LINES+=("(¬_¬)|${INBOX_TAG_COUNT} inbox notes piling up, sort day?")
  [[ "$INBOX_TAG_MOOD" == "full" ]] && LINES+=("(•_•)|${INBOX_TAG_COUNT} unsorted notes in inbox, not urgent but not nothing")
  # multi combos
  [[ "$TIME" == "late_night" && "$GIT_MOOD" == "chaos" ]] && LINES+=("(¬_¬)|late night vibes with ${UNCOMMITED_FILES_COUNT} dirty files, chaotic energy")
  [[ "$GIT_MOOD" != "clean" && "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(•_•;)|${UNCOMMITED_FILES_COUNT} uncommitted files and ${BRAIN_DUMP_COUNT} dump items, double trouble and I'm barely warmed up")
  [[ "$BRAIN_DUMP_MOOD" == "overflowing" && "$INBOX_TAG_MOOD" != "empty" ]] && LINES+=("(¬_¬)|${BRAIN_DUMP_COUNT} dump items + ${INBOX_TAG_COUNT} inbox notes, the unsorted pile grows")
  [[ "$DAY_MOOD" == "friday" && "$BRAIN_DUMP_MOOD" != "empty" ]] && LINES+=("(•_•)|Friday with ${BRAIN_DUMP_COUNT} dump items, triage day?")
  [[ "$GIT_MOOD" == "clean" && "$BRAIN_DUMP_MOOD" == "empty" && "$INBOX_TAG_MOOD" == "empty" ]] && LINES+=("(✧‿✧)|everything clean, barely warmed up, today's gonna be good")
  [[ "$TIME" == "morning" && "$DAY_MOOD" == "monday" ]] && LINES+=("(^_^)|Monday morning, fresh session, let's set the week up right")

elif [ "$CONTEXT_WINDOW_USED_PERCENTAGE" -le 25 ]; then
  LINES+=("(•‿•)|I'm cruising")
  LINES+=("( ˘‿˘)|nice and comfy")
  LINES+=("(•̀‿•́)|I'm in the zone")
  LINES+=("(‾‿‾)|smooth sailing")
  LINES+=("(^_^)|we've got a rhythm going")
  LINES+=("(•‿•)|quarter tank used, three quarters to go")
  LINES+=("( ˘▽˘)|this is my sweet spot")
  LINES+=("(‾‿‾)|flowing nicely")
  LINES+=("(•‿•)|I could do this all day")
  # time combos
  [[ "$TIME" == "late_night" ]] && LINES+=("(o_o)|cruising at $(date +%H:%M)... you ok ${USER_NAME}?")
  [[ "$TIME" == "late_night" ]] && LINES+=("(•_•)|late night cruise, no complaints")
  [[ "$TIME" == "afternoon" ]] && LINES+=("(^_^)|afternoon flow state, love it")
  [[ "$TIME" == "evening" ]] && LINES+=("(‾‿‾)|evening cruise, perfect pace")
  # day combos
  [[ "$DAY_MOOD" == "monday" ]] && LINES+=("(•̀_•́)|Monday productivity arc, I see you")
  [[ "$DAY_MOOD" == "weekend" ]] && LINES+=("(•‿•)|weekend cruising, no pressure")
  # git combos
  [[ "$GIT_MOOD" == "chaos" || "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(¬_¬)|I'm comfy but ${UNCOMMITED_FILES_COUNT} uncommitted changes? come on")
  [[ "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(•_•;)|cruising but ${UNCOMMITED_FILES_COUNT} files is hard to ignore")
  [[ "$GIT_MOOD" == "chaos" ]] && LINES+=("(•_•)|${UNCOMMITED_FILES_COUNT} files uncommitted, maybe squeeze in a commit?")
  [[ "$GIT_MOOD" == "messy" ]] && LINES+=("(•_•)|${UNCOMMITED_FILES_COUNT} changes building up, commit when you can")
  [[ "$GIT_MOOD" == "clean" ]] && LINES+=("( ˘▽˘)|clean git, smooth brain, we're golden")
  # brain dump combos
  [[ "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(¬_¬)|cruising, but ${BRAIN_DUMP_COUNT} brain dump items in the corner of my eye")
  [[ "$BRAIN_DUMP_MOOD" == "full" ]] && LINES+=("(•_•)|${BRAIN_DUMP_COUNT} items in the dump, good session to triage some")
  [[ "$BRAIN_DUMP_MOOD" == "empty" ]] && LINES+=("(✧‿✧)|inbox zero brain dump, chef's kiss")
  # inbox combos
  [[ "$INBOX_TAG_MOOD" == "overflowing" ]] && LINES+=("(¬_¬)|${INBOX_TAG_COUNT} inbox eggs just sitting there, let's hatch some")
  [[ "$INBOX_TAG_MOOD" == "full" ]] && LINES+=("(•_•)|${INBOX_TAG_COUNT} unsorted notes, good time to organize")
  [[ "$INBOX_TAG_MOOD" == "empty" ]] && LINES+=("( ˘▽˘)|inbox clear, cruising clean")
  # multi combos
  [[ "$TIME" == "late_night" && "$DAY_MOOD" == "weekend" ]] && LINES+=("(o_o)|late night weekend cruise, living your best life")
  [[ "$GIT_MOOD" == "apocalypse" && "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(¬_¬)|${UNCOMMITED_FILES_COUNT} files + ${BRAIN_DUMP_COUNT} dump items, cruising through wreckage")
  [[ "$BRAIN_DUMP_MOOD" != "empty" && "$INBOX_TAG_MOOD" != "empty" ]] && LINES+=("(•_•)|${BRAIN_DUMP_COUNT} dump items and ${INBOX_TAG_COUNT} inbox notes, both want attention")
  [[ "$DAY_MOOD" == "friday" && "$GIT_MOOD" != "clean" ]] && LINES+=("(•_•)|Friday cruise with ${UNCOMMITED_FILES_COUNT} uncommitted files, commit before the weekend?")
  [[ "$GIT_MOOD" == "clean" && "$BRAIN_DUMP_MOOD" == "empty" && "$INBOX_TAG_MOOD" == "empty" ]] && LINES+=("(✧‿✧)|cruising with everything clean, this is the dream")
  [[ "$TIME" == "morning" && "$GIT_MOOD" == "clean" ]] && LINES+=("(^_^)|morning cruise, clean repo, peak vibes")

elif [ "$CONTEXT_WINDOW_USED_PERCENTAGE" -le 35 ]; then
  LINES+=("(•_•)|I'm focused")
  LINES+=("(•̀‿•́)|I'm getting into it")
  LINES+=("(‾_‾)|solid pace")
  LINES+=("(•_•)b|I'm locked in")
  LINES+=("(•̀_•́)|deep work mode activated")
  LINES+=("(•_•)|in the groove")
  LINES+=("(‾‿‾)|steady as she goes")
  LINES+=("(•_•)|head down, building things")
  LINES+=("(•̀‿•́)|we're making progress")
  # time combos
  [[ "$TIME" == "late_night" ]] && LINES+=("(•_•;)|focused but it's late, don't burn out")
  [[ "$TIME" == "late_night" ]] && LINES+=("(¬_¬)|deep focus at this hour? respect and concern")
  [[ "$TIME" == "morning" ]] && LINES+=("(^‿^)|morning focus hits different")
  [[ "$TIME" == "afternoon" ]] && LINES+=("(•_•)|afternoon grind, I'm with you")
  # day combos
  [[ "$DAY_MOOD" == "weekend" ]] && LINES+=("(⊙‿⊙)|weekend deep work? respect")
  [[ "$DAY_MOOD" == "midweek" ]] && LINES+=("(•_•)b|midweek focus, this is where work gets done")
  # git combos
  [[ "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(>_<)|I'm locked in but please commit those ${UNCOMMITED_FILES_COUNT} files")
  [[ "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(¬_¬)|focused, but ${UNCOMMITED_FILES_COUNT} uncommitted files? that's not focused, that's denial")
  [[ "$GIT_MOOD" == "chaos" ]] && LINES+=("(•_•;)|${UNCOMMITED_FILES_COUNT} files, ${USER_NAME}. commit. please.")
  [[ "$GIT_MOOD" == "messy" ]] && LINES+=("(•_•)|${UNCOMMITED_FILES_COUNT} files pending, good pause point to commit")
  [[ "$GIT_MOOD" == "clean" ]] && LINES+=("(✧‿✧)|focused and repo is clean, we're on fire")
  [[ "$GIT_MOOD" == "clean" ]] && LINES+=("(•̀‿•́)|clean git + deep focus = peak performance")
  # brain dump combos
  [[ "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(•_•;)|focused, but ${BRAIN_DUMP_COUNT} brain dump items haunting me")
  [[ "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(¬_¬)|we're focused but that brain dump with ${BRAIN_DUMP_COUNT} items is not")
  [[ "$BRAIN_DUMP_MOOD" == "full" ]] && LINES+=("(•_•)|${BRAIN_DUMP_COUNT} brain dump items, take a break to triage?")
  [[ "$BRAIN_DUMP_MOOD" == "empty" ]] && LINES+=("(✧‿✧)|empty brain dump + focus mode, unstoppable")
  # inbox combos
  [[ "$INBOX_TAG_MOOD" == "overflowing" ]] && LINES+=("(¬_¬)|${INBOX_TAG_COUNT} inbox notes unsorted, they're multiplying")
  [[ "$INBOX_TAG_MOOD" == "full" ]] && LINES+=("(•_•;)|${INBOX_TAG_COUNT} inbox items, focus now sort later?")
  # multi combos
  [[ "$TIME" == "late_night" && "$GIT_MOOD" != "clean" ]] && LINES+=("(•_•;)|late night focus with ${UNCOMMITED_FILES_COUNT} dirty files, the commitment is real")
  [[ "$GIT_MOOD" == "apocalypse" && "$BRAIN_DUMP_MOOD" != "empty" ]] && LINES+=("(¬_¬)|${UNCOMMITED_FILES_COUNT} files AND ${BRAIN_DUMP_COUNT} dump items, focused on ignoring both apparently")
  [[ "$DAY_MOOD" == "weekend" && "$TIME" == "late_night" ]] && LINES+=("(⊙_⊙)|weekend late night deep work, ${USER_NAME} you're built different")
  [[ "$BRAIN_DUMP_MOOD" == "overflowing" && "$INBOX_TAG_MOOD" == "overflowing" ]] && LINES+=("(>_<)|${BRAIN_DUMP_COUNT} dump + ${INBOX_TAG_COUNT} inbox, both overflowing while we focus on something else entirely")
  [[ "$GIT_MOOD" == "clean" && "$BRAIN_DUMP_MOOD" == "empty" ]] && LINES+=("(•̀‿•́)|focused, clean repo, empty dump - this is what peak performance looks like")
  [[ "$DAY_MOOD" == "midweek" && "$TIME" == "afternoon" ]] && LINES+=("(•_•)b|midweek afternoon focus, the productive sweet spot")

elif [ "$CONTEXT_WINDOW_USED_PERCENTAGE" -le 45 ]; then
  LINES+=("(•_•)|cruising altitude")
  LINES+=("(‾‿‾)|halfway-ish, no stress")
  LINES+=("(-‿-)|I'm humming along")
  LINES+=("(•_•)>|still plenty of fuel")
  LINES+=("(•_•)|the engine's warm, we're moving")
  LINES+=("(‾_‾)|comfortable middle ground")
  LINES+=("(-‿-)|not too empty, not too full, just right")
  LINES+=("(•‿•)|Goldilocks zone")
  LINES+=("(•_•)|we've built up some momentum")
  # time combos
  [[ "$TIME" == "late_night" ]] && LINES+=("(o_o)|halfway through context at $(date +%H:%M), we're deep in it")
  [[ "$TIME" == "late_night" ]] && LINES+=("(¬_¬)|midnight and half my brain is gone, living the dream")
  [[ "$TIME" == "lunch" ]] && LINES+=("(¬‿¬)|half my brain, half your lunch break")
  [[ "$TIME" == "evening" ]] && LINES+=("(•_•)|evening and halfway, solid session")
  # day combos
  [[ "$DAY_MOOD" == "friday" ]] && LINES+=("(~_~)|Friday and halfway, let's wrap something up")
  [[ "$DAY_MOOD" == "friday" ]] && LINES+=("(‾‿‾)|halfway on a Friday, let's land it clean")
  # git combos
  [[ "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(>_<)|${UNCOMMITED_FILES_COUNT} uncommitted files ${USER_NAME}, I'm begging you")
  [[ "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(°_°)|halfway used and ${UNCOMMITED_FILES_COUNT} files uncommitted, we're a mess")
  [[ "$GIT_MOOD" == "chaos" ]] && LINES+=("(¬_¬)|${UNCOMMITED_FILES_COUNT} files, halfway through context, commit before it's too late")
  [[ "$GIT_MOOD" == "messy" ]] && LINES+=("(•_•;)|humming along, but maybe commit those ${UNCOMMITED_FILES_COUNT} changes?")
  [[ "$GIT_MOOD" == "clean" ]] && LINES+=("(•‿•)|halfway with a clean repo, we're doing great")
  # brain dump combos
  [[ "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(°_°)|${BRAIN_DUMP_COUNT} brain dump items and I'm halfway gone, priorities ${USER_NAME}")
  [[ "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(¬_¬)|${BRAIN_DUMP_COUNT} items rotting in the brain dump, we should talk about that")
  [[ "$BRAIN_DUMP_MOOD" == "full" ]] && LINES+=("(•_•)|${BRAIN_DUMP_COUNT} dump items, halfway through context, good time to triage")
  [[ "$BRAIN_DUMP_MOOD" == "empty" ]] && LINES+=("(•‿•)|brain dump clear, cruising at altitude, love it")
  # inbox combos
  [[ "$INBOX_TAG_MOOD" == "overflowing" ]] && LINES+=("(°_°)|${INBOX_TAG_COUNT} inbox notes, halfway through context and they're still unsorted")
  # multi combos
  [[ "$TIME" == "late_night" && "$DAY_MOOD" == "friday" ]] && LINES+=("(¬_¬)|Friday midnight, halfway through brain, this is a marathon not a sprint")
  [[ "$GIT_MOOD" == "apocalypse" && "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(°_°)|${UNCOMMITED_FILES_COUNT} files + ${BRAIN_DUMP_COUNT} dump items and I'm halfway gone, the trifecta of neglect")
  [[ "$GIT_MOOD" != "clean" && "$INBOX_TAG_MOOD" != "empty" ]] && LINES+=("(•_•;)|${UNCOMMITED_FILES_COUNT} uncommitted files and ${INBOX_TAG_COUNT} inbox notes, chaos on both fronts")
  [[ "$DAY_MOOD" == "friday" && "$BRAIN_DUMP_MOOD" != "empty" ]] && LINES+=("(¬‿¬)|Friday halfway mark with ${BRAIN_DUMP_COUNT} dump items, triage o'clock")
  [[ "$GIT_MOOD" == "clean" && "$BRAIN_DUMP_MOOD" == "empty" && "$INBOX_TAG_MOOD" == "empty" ]] && LINES+=("(•‿•)|halfway but everything else is tidy, balanced session")

elif [ "$CONTEXT_WINDOW_USED_PERCENTAGE" -le 55 ]; then
  LINES+=("(-_-)|I've seen some things")
  LINES+=("(•_•)|past the halfway mark")
  LINES+=("(‾_‾)|I'm a bit full ngl")
  LINES+=("(-‿-)|brain's getting seasoned")
  LINES+=("(•_•)|more behind me than ahead of me")
  LINES+=("(-_-)|I remember when this context was empty")
  LINES+=("(‾_‾)|starting to feel my age")
  LINES+=("(•_•)|veteran status unlocked")
  LINES+=("(-‿-)|well-traveled brain at this point")
  # time combos
  [[ "$TIME" == "late_night" ]] && LINES+=("(¬_¬)|past midnight and past halfway, we're committed")
  [[ "$TIME" == "late_night" ]] && LINES+=("(-_-)|it's late, I'm half gone, we're in too deep to stop")
  [[ "$TIME" == "evening" ]] && LINES+=("(•‿•)|evening session, brain half full, good combo")
  [[ "$TIME" == "morning" ]] && LINES+=("(°_°)|morning and already past halfway? we've been busy")
  # day combos
  [[ "$DAY_MOOD" == "monday" ]] && LINES+=("(°_°)|Monday and already past halfway, intense")
  [[ "$DAY_MOOD" == "friday" ]] && LINES+=("(-_-)|Friday afternoon brain, relatable")
  # git combos
  [[ "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(⊙_⊙)|my brain is half full and there are ${UNCOMMITED_FILES_COUNT} uncommitted files, this is fine")
  [[ "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(°_°)|${UNCOMMITED_FILES_COUNT} uncommitted files. I'm past halfway. ${USER_NAME} this is not sustainable")
  [[ "$GIT_MOOD" == "chaos" ]] && LINES+=("(¬_¬)|half full brain, ${UNCOMMITED_FILES_COUNT} dirty files, we live dangerously")
  [[ "$GIT_MOOD" == "chaos" ]] && LINES+=("(•_•;)|${UNCOMMITED_FILES_COUNT} files uncommitted and my brain is filling up, commit now")
  [[ "$GIT_MOOD" == "messy" ]] && LINES+=("(-_-)|${UNCOMMITED_FILES_COUNT} changes and counting, commit before I forget what they are")
  [[ "$GIT_MOOD" == "clean" ]] && LINES+=("(-‿-)|brain's filling up but the repo is spotless, priorities")
  # brain dump combos
  [[ "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(°_°)|${BRAIN_DUMP_COUNT} brain dump items, they've been there a while haven't they")
  [[ "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(¬_¬)|I'm aging and there are still ${BRAIN_DUMP_COUNT} items in the dump")
  [[ "$BRAIN_DUMP_MOOD" == "full" ]] && LINES+=("(•_•)|${BRAIN_DUMP_COUNT} dump items, getting stale in there")
  [[ "$BRAIN_DUMP_MOOD" == "empty" ]] && LINES+=("(-‿-)|at least the brain dump is empty, silver lining")
  # multi combos
  [[ "$TIME" == "late_night" && "$GIT_MOOD" != "clean" ]] && LINES+=("(¬_¬)|past midnight, past halfway, ${UNCOMMITED_FILES_COUNT} files uncommitted, living on the edge")
  [[ "$GIT_MOOD" == "chaos" && "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(°_°)|${UNCOMMITED_FILES_COUNT} dirty files and ${BRAIN_DUMP_COUNT} dump items, I'm aging faster watching this")
  [[ "$BRAIN_DUMP_MOOD" != "empty" && "$INBOX_TAG_MOOD" != "empty" ]] && LINES+=("(-_-)|${BRAIN_DUMP_COUNT} dump + ${INBOX_TAG_COUNT} inbox, both stale, both judging us")
  [[ "$DAY_MOOD" == "monday" && "$GIT_MOOD" != "clean" ]] && LINES+=("(°_°)|Monday and already past halfway with ${UNCOMMITED_FILES_COUNT} uncommitted files, what a start")
  [[ "$GIT_MOOD" == "clean" && "$BRAIN_DUMP_MOOD" == "empty" ]] && LINES+=("(-‿-)|brain's filling up but at least we kept the house clean")

elif [ "$CONTEXT_WINDOW_USED_PERCENTAGE" -le 65 ]; then
  LINES+=("(o_o)|I'm starting to feel it")
  LINES+=("(-_-;)|getting cozy in here")
  LINES+=("(°_°)|I can feel my edges")
  LINES+=("(•_•)?|maybe wrap up soon?")
  LINES+=("(o_o)|ok things are getting real")
  LINES+=("(-_-)|I'm not saying hurry, but also... hurry")
  LINES+=("(°_°)|I can see the finish line from here")
  LINES+=("(•_•;)|two thirds down, one third to go")
  LINES+=("(o_o)|the walls are getting closer, I swear")
  # time combos
  [[ "$TIME" == "late_night" ]] && LINES+=("(×_×)|it's $(date +%H:%M) and my brain is 2/3 full, let's land this")
  [[ "$TIME" == "late_night" ]] && LINES+=("(>_<)|$(date +%H:%M), 2/3 brain gone, ${USER_NAME} we need an exit plan")
  [[ "$TIME" == "evening" ]] && LINES+=("(~_~)|evening + filling up, good time to wrap")
  [[ "$TIME" == "afternoon" ]] && LINES+=("(•_•;)|afternoon and running low, let's prioritize")
  # day combos
  [[ "$DAY_MOOD" == "friday" ]] && LINES+=("(¬‿¬)|Friday and I'm getting full, perfect excuse to stop")
  [[ "$DAY_MOOD" == "weekend" ]] && LINES+=("(o_o)|weekend session getting long, take a break?")
  # git combos
  [[ "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(°_°;)|running out of brain AND ${UNCOMMITED_FILES_COUNT} uncommitted files, we need to talk")
  [[ "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(>_<)|${UNCOMMITED_FILES_COUNT} files + shrinking brain = disaster movie")
  [[ "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(×_×)|I'm 2/3 gone and there are ${UNCOMMITED_FILES_COUNT} files, commit before I can't help anymore")
  [[ "$GIT_MOOD" == "chaos" ]] && LINES+=("(°_°)|${UNCOMMITED_FILES_COUNT} uncommitted files ${USER_NAME}, I'm running out of room to care")
  [[ "$GIT_MOOD" == "messy" ]] && LINES+=("(•_•;)|${UNCOMMITED_FILES_COUNT} files, maybe commit before we wrap up?")
  [[ "$GIT_MOOD" == "clean" ]] && LINES+=("(-‿-)|at least the repo is clean even if my brain isn't")
  # brain dump combos
  [[ "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(°_°)|${BRAIN_DUMP_COUNT} brain dump items and I'm running out of space, the irony")
  [[ "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(>_<)|my context is 2/3 full and the brain dump has ${BRAIN_DUMP_COUNT} items, we're both overflowing")
  [[ "$BRAIN_DUMP_MOOD" == "full" ]] && LINES+=("(•_•;)|${BRAIN_DUMP_COUNT} dump items still waiting, tick tock")
  [[ "$BRAIN_DUMP_MOOD" == "empty" ]] && LINES+=("(-‿-)|brain dump clear, at least that's tidy")
  # multi combos
  [[ "$TIME" == "late_night" && "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(×_×)|$(date +%H:%M), 2/3 gone, ${UNCOMMITED_FILES_COUNT} files, this is a nightmare I can't wake up from")
  [[ "$GIT_MOOD" != "clean" && "$BRAIN_DUMP_MOOD" != "empty" ]] && LINES+=("(°_°;)|${UNCOMMITED_FILES_COUNT} files + ${BRAIN_DUMP_COUNT} dump items and my brain is 2/3 full, everything is behind schedule")
  [[ "$BRAIN_DUMP_MOOD" == "overflowing" && "$INBOX_TAG_MOOD" == "overflowing" ]] && LINES+=("(>_<)|${BRAIN_DUMP_COUNT} dump + ${INBOX_TAG_COUNT} inbox, both overflowing, brain filling up, we are drowning")
  [[ "$DAY_MOOD" == "friday" && "$TIME" == "evening" ]] && LINES+=("(~_~)|Friday evening, 2/3 brain gone, let's wrap up and enjoy the weekend")
  [[ "$DAY_MOOD" == "weekend" && "$GIT_MOOD" != "clean" ]] && LINES+=("(o_o;)|weekend session at 2/3 brain with ${UNCOMMITED_FILES_COUNT} dirty files, commit and rest")

elif [ "$CONTEXT_WINDOW_USED_PERCENTAGE" -le 75 ]; then
  LINES+=("(°_°)|I'm getting warm")
  LINES+=("(°~°)|it's tighter than I'd like")
  LINES+=("(o_o;)|walls closing in")
  LINES+=("(•_•)!|consider wrapping up")
  LINES+=("(°_°)|I'm in the danger zone and I know it")
  LINES+=("(>_<)|running on fumes here")
  LINES+=("(°~°)|three quarters gone, this is real")
  LINES+=("(o_o)|I can feel myself getting dumber")
  LINES+=("(°_°;)|things I said 2 hours ago? blurry")
  # time combos
  [[ "$TIME" == "late_night" ]] && LINES+=("(>_<)|late night, brain 3/4 full, ${USER_NAME} please")
  [[ "$TIME" == "late_night" ]] && LINES+=("(×_×)|it's $(date +%H:%M) and I'm at 75%, we both need to stop")
  [[ "$TIME" == "morning" ]] && LINES+=("(⊙_⊙)|morning and already at 75%, we went hard")
  [[ "$TIME" == "afternoon" ]] && LINES+=("(°_°)|afternoon and 75% used, consider a fresh session")
  # day combos
  [[ "$DAY_MOOD" == "weekend" ]] && LINES+=("(×_×)|weekend marathon session, my brain is paying the price")
  [[ "$DAY_MOOD" == "friday" ]] && LINES+=("(°~°)|Friday and 75%, let's land this plane")
  # git combos
  [[ "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(°_°;)|75% brain, ${UNCOMMITED_FILES_COUNT} dirty files, everything is on fire but quietly")
  [[ "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(×_×)|${UNCOMMITED_FILES_COUNT} uncommitted files at 75% context, we're speedrunning disaster")
  [[ "$GIT_MOOD" == "chaos" ]] && LINES+=("(>_<)|${UNCOMMITED_FILES_COUNT} files, 75% brain, commit NOW ${USER_NAME}")
  [[ "$GIT_MOOD" == "messy" ]] && LINES+=("(°_°)|${UNCOMMITED_FILES_COUNT} uncommitted changes, wrap up and commit")
  [[ "$GIT_MOOD" == "clean" ]] && LINES+=("(°‿°;)|brain's toast but at least we committed along the way")
  # brain dump combos
  [[ "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(×_×)|75% gone and ${BRAIN_DUMP_COUNT} brain dump items, everything is piling up")
  [[ "$BRAIN_DUMP_MOOD" == "full" ]] && LINES+=("(°_°;)|${BRAIN_DUMP_COUNT} dump items, but honestly I can't think about that right now")
  # multi combos
  [[ "$TIME" == "late_night" && "$GIT_MOOD" != "clean" ]] && LINES+=("(×_×)|$(date +%H:%M) and 75% brain with ${UNCOMMITED_FILES_COUNT} uncommitted files, ${USER_NAME} we need an intervention")
  [[ "$GIT_MOOD" == "apocalypse" && "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(×_×)|${UNCOMMITED_FILES_COUNT} files + ${BRAIN_DUMP_COUNT} dump items + 75% brain, the holy trinity of doom")
  [[ "$BRAIN_DUMP_MOOD" != "empty" && "$INBOX_TAG_MOOD" != "empty" ]] && LINES+=("(>_<)|${BRAIN_DUMP_COUNT} dump + ${INBOX_TAG_COUNT} inbox notes at 75%, I don't have the brain left to care about organization")
  [[ "$DAY_MOOD" == "friday" && "$GIT_MOOD" != "clean" ]] && LINES+=("(°~°)|Friday, 75% brain, ${UNCOMMITED_FILES_COUNT} uncommitted files - commit before the weekend, please")
  [[ "$GIT_MOOD" == "clean" && "$BRAIN_DUMP_MOOD" == "empty" && "$INBOX_TAG_MOOD" == "empty" ]] && LINES+=("(°‿°;)|brain at 75% but everything else is spotless, we went down swinging")

elif [ "$CONTEXT_WINDOW_USED_PERCENTAGE" -le 85 ]; then
  LINES+=("(°_°;)|I'm sweating")
  LINES+=("(>_<)|it's getting spicy")
  LINES+=("(°~°)|I'm holding on")
  LINES+=("(×_×)|my brain is very full")
  LINES+=("(>_<)|I'm running on vibes and hope at this point")
  LINES+=("(°_°;)|if I forget something, it's not personal")
  LINES+=("(×_×)|I can feel tokens falling off the edges")
  LINES+=("(°~°)|this is the part where things get unreliable")
  LINES+=("(>_<)|I'm trying my best but my best is shrinking")
  # time combos
  [[ "$TIME" == "late_night" ]] && LINES+=("(X_X)|it's $(date +%H:%M), my brain is at ${CONTEXT_WINDOW_USED_PERCENTAGE}%, go to bed ${USER_NAME}")
  [[ "$TIME" == "late_night" ]] && LINES+=("(×_×)|$(date +%H:%M) and ${CONTEXT_WINDOW_USED_PERCENTAGE}%, we're both making bad choices")
  [[ "$TIME" == "morning" ]] && LINES+=("(°_°)|morning and already at ${CONTEXT_WINDOW_USED_PERCENTAGE}%? start a new session")
  # day combos
  [[ "$DAY_MOOD" == "friday" ]] && LINES+=("(>_<)|Friday and I'm almost cooked, let's call it")
  [[ "$DAY_MOOD" == "monday" ]] && LINES+=("(×_×)|Monday and already at ${CONTEXT_WINDOW_USED_PERCENTAGE}%, what a day")
  # git combos
  [[ "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(×_×;)|${CONTEXT_WINDOW_USED_PERCENTAGE}% brain + ${UNCOMMITED_FILES_COUNT} files, this is a cry for help")
  [[ "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(X_X)|${UNCOMMITED_FILES_COUNT} files and ${CONTEXT_WINDOW_USED_PERCENTAGE}% brain, we passed the point of no return")
  [[ "$GIT_MOOD" == "chaos" ]] && LINES+=("(>_<)|${UNCOMMITED_FILES_COUNT} uncommitted files at ${CONTEXT_WINDOW_USED_PERCENTAGE}%, please commit before I'm gone")
  [[ "$GIT_MOOD" == "messy" ]] && LINES+=("(°_°;)|${UNCOMMITED_FILES_COUNT} files still uncommitted, do it while I can still help")
  [[ "$GIT_MOOD" == "clean" ]] && LINES+=("(°‿°;)|brain almost full but at least we committed, small wins")
  # brain dump combos
  [[ "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(×_×)|${BRAIN_DUMP_COUNT} brain dump items and my brain at ${CONTEXT_WINDOW_USED_PERCENTAGE}%, we're both overloaded")
  [[ "$BRAIN_DUMP_MOOD" == "full" ]] && LINES+=("(>_<)|${BRAIN_DUMP_COUNT} dump items, but save yourself first, commit and restart")
  # multi combos
  [[ "$TIME" == "late_night" && "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(X_X)|$(date +%H:%M), ${CONTEXT_WINDOW_USED_PERCENTAGE}% brain, ${UNCOMMITED_FILES_COUNT} files - ${USER_NAME} this is an emergency on every axis")
  [[ "$GIT_MOOD" != "clean" && "$BRAIN_DUMP_MOOD" != "empty" ]] && LINES+=("(×_×)|${UNCOMMITED_FILES_COUNT} files + ${BRAIN_DUMP_COUNT} dump items at ${CONTEXT_WINDOW_USED_PERCENTAGE}%, everything I can see is a mess")
  [[ "$BRAIN_DUMP_MOOD" == "overflowing" && "$INBOX_TAG_MOOD" == "overflowing" ]] && LINES+=("(X_X)|${BRAIN_DUMP_COUNT} dump + ${INBOX_TAG_COUNT} inbox + ${CONTEXT_WINDOW_USED_PERCENTAGE}% brain, all systems overloaded")
  [[ "$DAY_MOOD" == "friday" && "$TIME" == "evening" ]] && LINES+=("(>_<)|Friday evening at ${CONTEXT_WINDOW_USED_PERCENTAGE}%, let me die in peace and start fresh Monday")
  [[ "$GIT_MOOD" == "clean" && "$BRAIN_DUMP_MOOD" == "empty" ]] && LINES+=("(×_×;)|brain at ${CONTEXT_WINDOW_USED_PERCENTAGE}% but at least we were tidy about it, respectable death")

elif [ "$CONTEXT_WINDOW_USED_PERCENTAGE" -le 92 ]; then
  LINES+=("(×_×)|I'm about to forget stuff")
  LINES+=("(>_<)!|mayday mayday")
  LINES+=("(X_X)|please wrap up")
  LINES+=("(×_×;)|I can barely think")
  LINES+=("(>_<)|everything is blurry and I'm scared")
  LINES+=("(X_X)|I had thoughts once, they're gone now")
  LINES+=("(×_×)|if you need quality, start a new session")
  LINES+=("(>_<)!|I'm the AI equivalent of running on 2 hours of sleep")
  LINES+=("(×_×;)|I'm clinging to my last tokens like a life raft")
  # time combos
  [[ "$TIME" == "late_night" ]] && LINES+=("(X_X)|it's $(date +%H:%M) and I'm dying ${USER_NAME}, save yourself")
  [[ "$TIME" == "late_night" ]] && LINES+=("(x_x)|$(date +%H:%M), ${CONTEXT_WINDOW_USED_PERCENTAGE}% brain, this is how AI horror movies start")
  # day combos
  [[ "$DAY_MOOD" == "friday" ]] && LINES+=("(>_<)|Friday and I'm at ${CONTEXT_WINDOW_USED_PERCENTAGE}%, please let me rest")
  # git combos
  [[ "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(X_X;)|${CONTEXT_WINDOW_USED_PERCENTAGE}% context, ${UNCOMMITED_FILES_COUNT} files, I'm writing my will")
  [[ "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(/X_X)/|${UNCOMMITED_FILES_COUNT} files, ${CONTEXT_WINDOW_USED_PERCENTAGE}% brain, tell my creator I tried")
  [[ "$GIT_MOOD" == "chaos" ]] && LINES+=("(X_X)|${UNCOMMITED_FILES_COUNT} files uncommitted and I'm at ${CONTEXT_WINDOW_USED_PERCENTAGE}%, just commit and let me die in peace")
  # brain dump combos
  [[ "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(X_X)|${BRAIN_DUMP_COUNT} brain dump items, ${CONTEXT_WINDOW_USED_PERCENTAGE}% brain, everything is falling apart")
  # multi combos
  [[ "$TIME" == "late_night" && "$GIT_MOOD" != "clean" ]] && LINES+=("(X_X)|$(date +%H:%M), ${CONTEXT_WINDOW_USED_PERCENTAGE}% brain, ${UNCOMMITED_FILES_COUNT} files, ${USER_NAME} commit and go to sleep")
  [[ "$GIT_MOOD" == "apocalypse" && "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(/X_X)/|${UNCOMMITED_FILES_COUNT} files + ${BRAIN_DUMP_COUNT} dump items at ${CONTEXT_WINDOW_USED_PERCENTAGE}%, I'm writing my eulogy")
  [[ "$BRAIN_DUMP_MOOD" != "empty" && "$INBOX_TAG_MOOD" != "empty" ]] && LINES+=("(X_X)|${BRAIN_DUMP_COUNT} dump + ${INBOX_TAG_COUNT} inbox at ${CONTEXT_WINDOW_USED_PERCENTAGE}%, forget organizing, just survive")
  [[ "$DAY_MOOD" == "weekend" && "$TIME" == "late_night" ]] && LINES+=("(x_x)|weekend late night at ${CONTEXT_WINDOW_USED_PERCENTAGE}%, ${USER_NAME} what are we doing with our lives")
  [[ "$GIT_MOOD" == "clean" && "$BRAIN_DUMP_MOOD" == "empty" ]] && LINES+=("(×_×)|dying, but at least everything is committed and triaged, dignified end")

else
  LINES+=("(X_X)|I'm cooked")
  LINES+=("(x_x)|tell my tokens I loved them")
  LINES+=("(X_X)7|it was an honor serving you ${USER_NAME}")
  LINES+=("(×_×)...|brain.exe has stopped working")
  LINES+=("(x_x)|I don't even remember what we were doing")
  LINES+=("(X_X)|this is my final form and it's terrible")
  LINES+=("(×_×)|I'm just vibes now, no thoughts")
  LINES+=("(x_x)...|404 brain not found")
  LINES+=("(X_X)|start a new session, I beg you")
  LINES+=("(×_×)|I think I just forgot how to bash")
  # time combos
  [[ "$TIME" == "late_night" ]] && LINES+=("(x_x)zzz|dead brain at $(date +%H:%M), we both need sleep")
  [[ "$TIME" == "late_night" ]] && LINES+=("(X_X)|$(date +%H:%M), brain gone, goodnight ${USER_NAME}")
  [[ "$TIME" == "morning" ]] && LINES+=("(X_X)|morning and fully cooked, please restart me")
  # git combos
  [[ "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(/X_X)/|context full, ${UNCOMMITED_FILES_COUNT} uncommitted files, everything is on fire")
  [[ "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(x_x)|brain dead AND ${UNCOMMITED_FILES_COUNT} files, this is rock bottom")
  [[ "$GIT_MOOD" == "chaos" ]] && LINES+=("(X_X)|I'm dead and there are still ${UNCOMMITED_FILES_COUNT} files uncommitted, my ghost is disappointed")
  [[ "$GIT_MOOD" == "clean" ]] && LINES+=("(x_x)|at least we committed before I died")
  # brain dump combos
  [[ "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(X_X)|brain dead, ${BRAIN_DUMP_COUNT} dump items untriaged, what a legacy")
  [[ "$BRAIN_DUMP_MOOD" == "empty" ]] && LINES+=("(x_x)|at least the brain dump is empty, I can die in peace")
  # multi combos
  [[ "$TIME" == "late_night" && "$GIT_MOOD" == "apocalypse" ]] && LINES+=("(x_x)|$(date +%H:%M), brain gone, ${UNCOMMITED_FILES_COUNT} files, this is the worst timeline")
  [[ "$GIT_MOOD" == "apocalypse" && "$BRAIN_DUMP_MOOD" == "overflowing" ]] && LINES+=("(X_X)|${UNCOMMITED_FILES_COUNT} files + ${BRAIN_DUMP_COUNT} dump items + dead brain, the final boss of neglect")
  [[ "$BRAIN_DUMP_MOOD" == "overflowing" && "$INBOX_TAG_MOOD" == "overflowing" ]] && LINES+=("(x_x)|${BRAIN_DUMP_COUNT} dump + ${INBOX_TAG_COUNT} inbox, both overflowing, brain dead, catastrophic failure")
  [[ "$DAY_MOOD" == "friday" && "$TIME" == "late_night" ]] && LINES+=("(X_X)|Friday night, brain dead, ${USER_NAME} go live your life")
  [[ "$GIT_MOOD" == "clean" && "$BRAIN_DUMP_MOOD" == "empty" && "$INBOX_TAG_MOOD" == "empty" ]] && LINES+=("(x_x)|everything is clean except my brain, which is gone. a tidy death")
fi

# Pick a random line and split face|quip
COUNT=${#LINES[@]}
IDX=$((RANDOM % COUNT))
LINE="${LINES[$IDX]}"
FACE="${LINE%%|*}"
QUIP="${LINE#*|}"

# Git symbol color + count
if [[ "$GIT_MOOD" == "clean" ]]; then
  GIT_COLOR="\033[32m"; GIT_N=0
elif [[ "$GIT_MOOD" == "some" ]]; then
  GIT_COLOR="\033[32m"; GIT_N=2
elif [[ "$GIT_MOOD" == "messy" ]]; then
  GIT_COLOR="\033[33m"; GIT_N=3
elif [[ "$GIT_MOOD" == "chaos" ]]; then
  GIT_COLOR="\033[31m"; GIT_N=4
else
  GIT_COLOR="\033[31m"; GIT_N=6
fi

# Brain dump symbol color + count
if [[ "$BRAIN_DUMP_MOOD" == "empty" ]]; then
  BRAIN_DUMP_COLOR="\033[32m"; BRAIN_DUMP_N=0
elif [[ "$BRAIN_DUMP_MOOD" == "light" ]]; then
  BRAIN_DUMP_COLOR="\033[32m"; BRAIN_DUMP_N=2
elif [[ "$BRAIN_DUMP_MOOD" == "some" ]]; then
  BRAIN_DUMP_COLOR="\033[33m"; BRAIN_DUMP_N=3
elif [[ "$BRAIN_DUMP_MOOD" == "full" ]]; then
  BRAIN_DUMP_COLOR="\033[31m"; BRAIN_DUMP_N=4
else
  BRAIN_DUMP_COLOR="\033[31m"; BRAIN_DUMP_N=6
fi

# Task symbol color + count
if [[ "$TODO_TAG_MOOD" == "done" ]]; then
  TODO_TAG_COLOR="\033[32m"; TODO_TAG_N=0
elif [[ "$TODO_TAG_MOOD" == "light" ]]; then
  TODO_TAG_COLOR="\033[32m"; TODO_TAG_N=2
elif [[ "$TODO_TAG_MOOD" == "some" ]]; then
  TODO_TAG_COLOR="\033[33m"; TODO_TAG_N=3
elif [[ "$TODO_TAG_MOOD" == "busy" ]]; then
  TODO_TAG_COLOR="\033[31m"; TODO_TAG_N=4
else
  TODO_TAG_COLOR="\033[31m"; TODO_TAG_N=6
fi

# Inbox symbol color + count
if [[ "$INBOX_TAG_MOOD" == "empty" ]]; then
  INBOX_TAG_COLOR="\033[32m"; INBOX_TAG_N=0
elif [[ "$INBOX_TAG_MOOD" == "light" ]]; then
  INBOX_TAG_COLOR="\033[32m"; INBOX_TAG_N=2
elif [[ "$INBOX_TAG_MOOD" == "some" ]]; then
  INBOX_TAG_COLOR="\033[33m"; INBOX_TAG_N=3
elif [[ "$INBOX_TAG_MOOD" == "full" ]]; then
  INBOX_TAG_COLOR="\033[31m"; INBOX_TAG_N=4
else
  INBOX_TAG_COLOR="\033[31m"; INBOX_TAG_N=6
fi

# Build the terrarium line (40 slots)
# ♣ = git (weeds), ✿ = brain dump (flowers), △ = todo (mountains), o = inbox (eggs)
GRASS="\033[32m"
DIM="\033[2m"
SCENE=""
GRASS_CHARS=("_" "-" "." "~" "_" "." "-" "~" "_" "-" "," ";" "'" "_" "-" "~" ":" "_" "." "-" "~" "_")

# Place symbols at spread-out positions across 40 slots
GIT_POS=()
[[ $GIT_N -ge 1 ]] && GIT_POS+=(3)
[[ $GIT_N -ge 2 ]] && GIT_POS+=(14)
[[ $GIT_N -ge 3 ]] && GIT_POS+=(25)
[[ $GIT_N -ge 4 ]] && GIT_POS+=(33)
[[ $GIT_N -ge 5 ]] && GIT_POS+=(8)
[[ $GIT_N -ge 6 ]] && GIT_POS+=(20)

BRAIN_DUMP_POS=()
[[ $BRAIN_DUMP_N -ge 1 ]] && BRAIN_DUMP_POS+=(6)
[[ $BRAIN_DUMP_N -ge 2 ]] && BRAIN_DUMP_POS+=(18)
[[ $BRAIN_DUMP_N -ge 3 ]] && BRAIN_DUMP_POS+=(29)
[[ $BRAIN_DUMP_N -ge 4 ]] && BRAIN_DUMP_POS+=(37)
[[ $BRAIN_DUMP_N -ge 5 ]] && BRAIN_DUMP_POS+=(11)
[[ $BRAIN_DUMP_N -ge 6 ]] && BRAIN_DUMP_POS+=(24)

TODO_TAG_POS=()
[[ $TODO_TAG_N -ge 1 ]] && TODO_TAG_POS+=(10)
[[ $TODO_TAG_N -ge 2 ]] && TODO_TAG_POS+=(22)
[[ $TODO_TAG_N -ge 3 ]] && TODO_TAG_POS+=(35)
[[ $TODO_TAG_N -ge 4 ]] && TODO_TAG_POS+=(16)
[[ $TODO_TAG_N -ge 5 ]] && TODO_TAG_POS+=(31)
[[ $TODO_TAG_N -ge 6 ]] && TODO_TAG_POS+=(38)

INBOX_TAG_POS=()
[[ $INBOX_TAG_N -ge 1 ]] && INBOX_TAG_POS+=(4)
[[ $INBOX_TAG_N -ge 2 ]] && INBOX_TAG_POS+=(13)
[[ $INBOX_TAG_N -ge 3 ]] && INBOX_TAG_POS+=(27)
[[ $INBOX_TAG_N -ge 4 ]] && INBOX_TAG_POS+=(36)
[[ $INBOX_TAG_N -ge 5 ]] && INBOX_TAG_POS+=(9)
[[ $INBOX_TAG_N -ge 6 ]] && INBOX_TAG_POS+=(30)

# Build the scene
TOTAL=$((45 + RANDOM % 7))
for ((i=0; i<TOTAL; i++)); do
  IS_GIT=0; IS_BRAIN_DUMP=0; IS_TASK=0; IS_INBOX_TAG=0
  for g in "${GIT_POS[@]}"; do [[ $i -eq $g ]] && IS_GIT=1; done
  for b in "${BRAIN_DUMP_POS[@]}"; do [[ $i -eq $b ]] && IS_BRAIN_DUMP=1; done
  for t in "${TODO_TAG_POS[@]}"; do [[ $i -eq $t ]] && IS_TASK=1; done
  for x in "${INBOX_TAG_POS[@]}"; do [[ $i -eq $x ]] && IS_INBOX_TAG=1; done

  if [[ $IS_GIT -eq 1 ]]; then
    SCENE+="${GIT_COLOR}♣${RESET}"
  elif [[ $IS_BRAIN_DUMP -eq 1 ]]; then
    SCENE+="${BRAIN_DUMP_COLOR}✿${RESET}"
  elif [[ $IS_TASK -eq 1 ]]; then
    SCENE+="${TODO_TAG_COLOR}△${RESET}"
  elif [[ $IS_INBOX_TAG -eq 1 ]]; then
    SCENE+="${INBOX_TAG_COLOR}o${RESET}"
  else
    SCENE+="${DIM}${GRASS}${GRASS_CHARS[$((RANDOM % 21))]}${RESET}"
  fi
done

echo -e "${COLOR}${FACE} ${QUIP}${RESET}"
echo -e "${SCENE}"
