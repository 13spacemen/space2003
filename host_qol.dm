// Host quality-of-life additions. None of this changes gameplay; it is kept in
// its own file so the original 2003 code stays easy to compare against.

#define MAX_SAY_LENGTH 300
#define MAX_NAME_LENGTH 32
#define PLAYER_SAVEFILE "data/players.sav"

// --- Hotkey mode -----------------------------------------------------------
// skin.dmf has two macro sets: "macro" (the classic arrow keys) and "hotkeys"
// (WASD to move, T to talk). Tab or the File menu switches between them.

/client/var/hotkeys = FALSE

/client/verb/hotkey_mode()
	set name = "hotkey-mode"
	set desc = "Switch between arrow keys and WASD hotkeys (T to talk)"
	set_hotkeys(!hotkeys)
	src << "\blue Hotkey mode is now <B>[hotkeys ? "ON" : "OFF"]</B>. [hotkeys ? "WASD moves, T talks." : "Arrow keys move, type in the command bar to talk."] Press Tab to switch."
	var/savefile/F = new(PLAYER_SAVEFILE)
	F["[ckey]/hotkeys"] << hotkeys

/client/proc/set_hotkeys(on)
	hotkeys = on
	if(hotkeys)
		// Keys must reach the map, not the command bar, for WASD to work.
		winset(src, null, "mainwindow.macro=hotkeys;menu.hotkeys.is-checked=true;mapwindow.map.focus=true")
	else
		winset(src, null, "mainwindow.macro=macro;menu.hotkeys.is-checked=false;mainwindow.input.focus=true")

// --- Login: restore preferences; How to Play for new players, the changelog
// for returning players who haven't seen the latest update ------------------

/client/New()
	. = ..()
	var/savefile/F = new(PLAYER_SAVEFILE)
	var/seen
	var/seen_changelog
	var/saved_hotkeys
	F["[ckey]/seen"] >> seen
	F["[ckey]/changelog"] >> seen_changelog
	F["[ckey]/hotkeys"] >> saved_hotkeys
	if(saved_hotkeys)
		set_hotkeys(TRUE)
	var/version = changelog_version()
	F["[ckey]/changelog"] << version
	if(!seen)
		// New players get How to Play; the changelog would only be noise.
		F["[ckey]/seen"] << TRUE
		spawn(10)
			if(src)
				show_help()
	else if(seen_changelog != version)
		spawn(10)
			if(src)
				show_changelog()

// --- Say and radio: escape HTML, cap the length, log everything ------------

/proc/sanitize_say(message)
	message = copytext(message, 1, MAX_SAY_LENGTH + 1)
	return html_encode(message)

// Names (such as the one typed into the ID card computer) become the wearer's
// mob name, which shows in the stat panels as plain text, so tags are removed
// rather than escaped.
/proc/sanitize_name(name)
	name = copytext(name, 1, MAX_NAME_LENGTH + 1)
	name = replacetext(name, "<", "")
	return replacetext(name, ">", "")

// Without this, a player whose name starts with a lowercase letter is "the
// name". Usernames often do on SS14; BYOND's own handling is left as it is.
/proc/proper_name(name)
#ifdef OPENDREAM
	return "\proper[name]"
#else
	return name
#endif

/proc/log_say(mob/speaker, message, channel = "say")
	var/state = "alive"
	if(speaker.stat == 1)
		state = "unconscious"
	else if(speaker.stat > 1)
		state = "dead"
	if(speaker.muted)
		state += ", muted"
	var/where = "nowhere"
	var/atom/A = speaker
	while(A && !isturf(A))
		A = A.loc
	if(A)
		where = "[A.x],[A.y],[A.z]"
	var/log = file("logs/chat-[time2text(world.realtime, "YYYY-MM-DD")].log")
	log << "[time2text(world.timeofday, "hh:mm:ss")] [channel] [speaker.ckey] ([speaker.name]) \[[state]\] ([where]): [message]"

// --- Runtime error log ------------------------------------------------------
// Runtime errors still show up where they always did; this also keeps them in
// logs/runtime-DATE.log. After the first time, an error on the same line is
// only counted: it is mentioned again the 10th, 100th, 1000th... time.
// BYOND itself leaves out the call stack (E.desc) after about 100 errors.

/world/Error(exception/E)
	..()
	if(istype(E))
		log_runtime(E, usr)

/proc/log_runtime(exception/E, mob/user)
	var/static/list/times_seen = list() // Starts again when the world reboots
	var/log = file("logs/runtime-[time2text(world.realtime, "YYYY-MM-DD")].log")
	var/time = time2text(world.timeofday, "hh:mm:ss")
	var/source = E.file ? "[E.file]:[E.line]" : "[E.name]"
	var/count = times_seen[source] + 1
	times_seen[source] = count
	if(count > 1)
		while(count >= 10 && count % 10 == 0)
			count /= 10
		if(count == 1)
			log << "[time] seen [times_seen[source]] times since the last restart: [source]: [E.name]"
		return

#ifdef OPENDREAM
	var/platform = "OpenDream"
#else
	var/platform = "BYOND"
#endif
	var/players = 0
	for(var/client/C)
		players++
	var/seconds = round(world.time / 10)
	log << "[time] [platform], [round(seconds / 60)]m [seconds % 60]s after the last restart, mode: [ticker ? ticker:mode : "not started"], players: [players]"
	log << "[source]: [E.name]"
	if(ismob(user))
		log << "usr: [user.key] ([user.name]) at [user.x],[user.y],[user.z]"
	log << "[E.desc]\n"

// --- Live hub status: the static text from /world/status plus the mode ------

var/base_status

/proc/update_status()
	// master_mode is what players were told; for secret rounds that hides the
	// real mode, just as the round start announcement does.
	var/mode = uppertext(copytext(master_mode, 1, 2)) + copytext(master_mode, 2)
	var/round = ticker ? "round in progress" : "round starting soon"
	world.status = "[base_status]<br>Mode: <B>[mode]</B> ([round])"

// --- Changelog --------------------------------------------------------------

// changelog.html is built into the .rsc when the game is compiled. Its version
// is the date in its <meta name="changelog-version"> tag; changing that date
// shows the changelog again to returning players.

/proc/changelog_version()
	var/global/version
	if(isnull(version))
		version = ""
		var/text = file2text('changelog.html')
		var/marker = "name=\"changelog-version\" content=\""
		var/start = findtext(text, marker)
		if(start)
			start += length(marker)
			version = copytext(text, start, findtext(text, "\"", start))
	return version

/client/verb/changelog()
	set desc = "Show what has changed since the 2003 version"
	show_changelog()

/client/proc/show_changelog()
	src << browse('changelog.html', "window=changelog;size=600x640")

// --- Player guide -----------------------------------------------------------

/client/verb/guide()
	set desc = "Open the full player guide"
	show_guide()

/client/proc/show_guide()
	src << browse('guide.html', "window=guide;size=720x760")
