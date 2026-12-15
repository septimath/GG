extends RefCounted
## One suspended cell at a time. All mesh creation stays on the main thread (Web).
## Synchronous builders and automated geometry checks leave deadline at zero.
signal resume_job(keep:bool)
var deadline:int=0
var cancelled:=false

func checkpoint()->bool:
	if cancelled: return false
	if deadline and Time.get_ticks_usec()>=deadline: return await resume_job
	return true
