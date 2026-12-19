/area/shuttle

/turf/station/shuttle
	icon = 'icons/shuttle.dmi'

/turf/station/shuttle/wall
	icon_state = "wall"
	opacity = TRUE
	density = TRUE
	updatecell = FALSE

/turf/station/shuttle/floor
	icon_state = "floor"
	updatecell = TRUE

/obj/computer/shuttle
	icon = 'icons/shuttle.dmi'
	icon_state = "shuttlecom"
	density = TRUE
	var/list/authorized = list()
	var/auth_need = 3

/obj/computer/shuttle/verb/restabalize()
	set src in oview(1)
	world << "\red<B>Restabalizing shuttle atmosphere!</B>"
	var/A = locate(/area/shuttle)
	for(var/turf/T in A)
		T:oxygen = 1000
		T:poison = 0
		T:firelevel = 0
		T:co2 = 0
	world << "\red<B>Shuttle Restabalized!</B>"

/obj/computer/shuttle/attackby(obj/W, mob/user)
	if(!istype(W, /obj/item/weapon/card/id) || (!ticker || (!ticker:shuttle_entered || !user)))
		return
	if(W:access_level < 1)
		user << "The access level ([W:access_level]) of [W:registered] card is not high enough. (It must be at least level 1.)"
		return
	var/choice = alert(user, "Would you like to (un)authorize a shortened launch time? [auth_need - authorized:len] authorization\s are still needed. Use abort to cancel all authorizations.", "Shuttle Launch", "Authorize", "Repeal", "Abort")
	switch(choice)
		if("Authorize")
			authorized -= W:registered
			authorized += W:registered
			if(auth_need - authorized:len > 0)
				world << "\blue<B>Alert: [auth_need - authorized:len] authorizations needed until shuttle is launched early</B>"
			else
				world << "\blue<B>Alert: Shuttle launch time shortened to 10 seconds!</B>"
				ticker:timeleft = 10
				del(authorized)
		if("Repeal")
			authorized -= W:registered
			world << "\blue<B>Alert: [auth_need - authorized:len] authorizations needed until shuttle is launched early</B>"
		if("Abort")
			world << "\blue<B>All authorizations to shorting time for shuttle launch have been revoked!</B>"
			del(authorized)

/obj/shuttle/door
	icon = 'icons/shuttle.dmi'
	icon_state = "door1"
	opacity = TRUE
	density = TRUE
	var/visible = TRUE
	var/operating
	anchored = TRUE

/obj/shuttle/door/New()
	var/T = loc
	if(isturf(T))
		if(density)
			T:updatecell = FALSE

/obj/shuttle/door/Move(turf/NewLoc)
	. = ..()
	if(density)
		var/location = loc
		if(isturf(location))
			location:updatecell = FALSE

/obj/shuttle/door/verb/open()
	set src in oview(1)
	if(operating)
		return
	operating = TRUE
	flick("doorc0", src)
	icon_state = "door0"
	sleep(15)
	density = FALSE
	opacity = FALSE
	var/T = loc
	if(isturf(T))
		T:updatecell = TRUE
	verbs -= /obj/shuttle/door/verb/open
	verbs += /obj/shuttle/door/proc/close
	operating = FALSE

/obj/shuttle/door/proc/close()
	set src in oview(1)
	if(operating)
		return
	operating = TRUE
	flick("doorc1", src)
	icon_state = "door1"
	density = TRUE
	if(visible)
		opacity = TRUE
	var/T = loc
	if(isturf(T))
		T:updatecell = FALSE
	sleep(15)
	verbs += /obj/shuttle/door/verb/open
	verbs -= /obj/shuttle/door/proc/close
	operating = FALSE
