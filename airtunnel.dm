/turf/station/airtunnel
	icon = 'icons/airtunnel.dmi'
	var/activated = TRUE

/turf/station/airtunnel/proc/activate()
	return

/turf/station/airtunnel/proc/deactivate()
	updatecell = TRUE
	activated = FALSE
	icon_state = "space"
	name = "space"
	oxygen = 0
	poison = 0
	co2 = 0
	density = FALSE
	opacity = FALSE

/turf/station/airtunnel/floor
	icon_state = "floor"
	updatecell = TRUE

/turf/station/airtunnel/floor/activate()
	icon_state = "floor"
	name = "floor"
	oxygen = 1000
	activated = TRUE

/turf/station/airtunnel/wall
	icon_state = "wall"
	opacity = TRUE
	density = TRUE
	updatecell = FALSE

/turf/station/airtunnel/wall/activate()
	icon_state = "wall"
	name = "wall"
	density = TRUE
	opacity = TRUE
	updatecell = FALSE
	activated = TRUE
	oxygen = 100

/turf/station/airtunnel/updatecell()
	if(activated)
		..()
	else
		return

/turf/station/airtunnel/Entered(atom/movable/A)
	if(activated)
		..()
	else
		spawn(3)
			if(A && A:loc == src)
				step(A, WEST)

/obj/computer/airtunnel
	name = "Air Tunnel Alert"
	icon = 'icons/airtunnel.dmi'
	icon_state = "console1"
	var/status = 1

/obj/computer/airtunnel/primary
	name = "Air Tunnel Controller"
	icon = 'icons/airtunnelcomputer.dmi'
	density = TRUE

/obj/computer/airtunnel/primary/verb/toggletunnel()
	set src in oview(1)
	if(usr.stat)
		return
	status = !status
	if(status)
		for(var/turf/station/airtunnel/at in world)
			at:activate()
	else
		for(var/turf/station/airtunnel/at in world)
			at:deactivate()
	for(var/obj/computer/airtunnel/atc in world)
		atc:icon_state = "console[status]"
		atc:status = status
