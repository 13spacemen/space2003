/turf/station/floor/maintain
	var/pmlevel
	var/omlevel

/turf/station/floor/grid
	icon = 'icons/weap_sat.dmi'
	icon_state = "grid"

/turf/station/floor/maintain/New()
	..()
	name = "floor"

/turf/station/floor/maintain/updatecell()
	..()
	poison = pmlevel
	oxygen = omlevel

/obj/station/alerter
	name = "Technician"
	icon = 'icons/turfs.dmi'
	icon_state = "mob0"
	density = TRUE

/obj/station/alerter/verb/talk()
	set src in oview(1)
	view(2, src) << "\blue<B>[src]</B>:[desc]\n"

/client/Topic(href)
	if(href == "help")
		show_help()
		return
	if(href == "guide")
		show_guide()
		return
	if(href == "changelog")
		show_changelog()
		return
	..()

/client/proc/show_help()
	src << browse({"<html><head><title>How to Play</title></head>
<body style="font-family: Verdana, sans-serif; font-size: 12px;">
<h2>Space Station 13 - How to Play</h2>
You are a member of the research staff on Space Station 13. Each round ends when the
emergency shuttle arrives and leaves. Survive, do your job, and get off the station.

<h3>Controls</h3>
<ul>
<li><b>Arrow keys</b> - move (no diagonals). Walk into loose objects to push them.</li>
<li><b>Tab</b> - turn hotkey mode on or off (also in the File menu). In hotkey mode
 <b>W A S D</b> move and <b>T</b> opens a box to talk. Your choice is remembered.</li>
<li><b>Right-click</b> anything next to you (or in your Inventory tab) for its actions:
 get, drop, pull, open, wear, throw and so on.</li>
<li><b>Double-click an item in your Inventory</b> to equip it (hold it in your hand).
 It is marked "equipped".</li>
<li><b>Double-click something next to you</b> to use your equipped item on it
 (hit someone, cut a wire, weld, fix a floor...).</li>
<li><b>Unequip</b> - the button in the bottom bar, or the <i>unequip</i> command.</li>
<li><b>Talk</b> - type <tt>say "hello"</tt> in the command bar, or press <b>T</b> in hotkey mode.
 Only people who can see you hear it.</li>
<li><b>Pull</b> - right-click an object or person and choose <i>pull</i>; click the pull icon
 in the bottom bar to let go.</li>
<li><b>Throw</b> - right-click an item you carry and choose <i>throw</i>. It flies the way you face.</li>
<li><b>who</b> lists the players online. </li>
<li><b>changelog</b> shows what has changed since the 2003 version.</li>
<li><b>guide</b> opens the full player guide, with every item, machine and number explained.</li>
</ul>

<h3>Status icons (right side of the screen)</h3>
<ul>
<li><b>Internals</b> (top) - lit when you breathe from a tank. Click it to stop.</li>
<li><b>Oxygen</b> - flashes when there is not enough air to breathe.</li>
<li><b>Toxin</b> - flashes when you breathe plasma.</li>
<li><b>Fire</b> - flashes when you are burning.</li>
<li><b>Health</b> (bottom) - how hurt you are.</li>
</ul>
The <b>Status</b> tab shows the time left until the shuttle arrives and your tank's contents.

<h3>Surviving</h3>
<ul>
<li><b>Breathing from a tank:</b> wear a gas mask (right-click it, <i>wear</i>), then right-click
 an oxygen tank you carry and choose <i>setinternal</i>.</li>
<li>Hull breaches let the air out. Fix floors with tiles, walls with metal sheets, and close
 off the area. A fire suit and gas mask protect you from fire and plasma.</li>
<li>Hurt players can be healed in the sleeper or the cryo cell in medical.</li>
</ul>
For much more, read the <a href="?guide">full player guide</a>.

<h3>Your ID card and job</h3>
When the round starts everyone gets a job and an ID card. To open a door, <b>equip</b> your
ID card (double-click it in your Inventory) and double-click the door. The numbers on the card are
your access levels: <i>general&gt;lab-engine-air</i>.

<h3>Game modes</h3>
<ul>
<li><b>Traitor</b> - one player is secretly the traitor. The traitor wins by being the only
 one alive on the escape shuttle. Everyone else must stop them.</li>
<li><b>Meteor</b> - meteors are hitting the station. Stay alive and escape.</li>
<li><b>Extended</b> - 40 minutes of free role-play.</li>
<li><b>Secret</b> - traitor or meteor, picked at random.</li>
</ul>
In traitor and meteor rounds the shuttle arrives after 10 minutes (40 in extended).
Once it docks you have <b>3 minutes</b> to get on board. Escape pods are a last resort.

<h3>If you die</h3>
Use <i>watch</i> to follow another player. In Extended mode you can use <i>abandon_mob</i> to
come back as a new character.
</body></html>"}, "window=help;size=520x640")
