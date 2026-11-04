extends Control

#SCPI information
const SCPI_HOST : String = "127.0.0.1"
const SCPI_PORT : int = 19542 # default value is 19542, can be set in libreVNA-GUI

var SCPI_stream : StreamPeerTCP = StreamPeerTCP.new()
var SCPI_status : int

signal RequestTOFReading()
signal MoveGantry()

var available_stream_bytes : int = 0
var response : String
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	set_process(false)

func send_SCPI_command(cmd : String):
	SCPI_status = SCPI_stream.get_status()
	if(SCPI_stream.get_status() != StreamPeerTCP.STATUS_CONNECTED):
		print("not connected to VNA")
		print(SCPI_stream.get_status())
		return
	SCPI_status = SCPI_stream.put_data((cmd + "\n").to_ascii_buffer())
	if(SCPI_status != OK):
		print("error sending data")
		
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void: # repeatedly reads from SCPI server
	SCPI_stream.poll()
	available_stream_bytes = SCPI_stream.get_available_bytes()
	if(available_stream_bytes > 0):
		response = SCPI_stream.get_utf8_string(available_stream_bytes).strip_edges()
		print(response)



func _on_calibration_pressed() -> void:
	LibreVNA_calibration()
	set_process(true)

func _on_start_stop_pressed() -> void:
	#RequestTOFReading.emit()
	VNA_frequency_sweep()

func LibreVNA_calibration():
	# connecting to the SCPI server (Hosted by LibreVNA-GUI)
	SCPI_status = SCPI_stream.connect_to_host(SCPI_HOST,SCPI_PORT)
	if(SCPI_status != OK):
		print("error connecting to ", SCPI_HOST, ":", SCPI_PORT)
	else:
		print("successfully connected to ", SCPI_HOST, ":", SCPI_PORT)

	while(SCPI_stream.get_status() == StreamPeerTCP.STATUS_CONNECTING): # loop until fully connected
		SCPI_stream.poll()
		await get_tree().process_frame # need to wait for the next frame or the whole thing crashes
	print("test")
	send_SCPI_command("*IDN?") # ask what the device is
	send_SCPI_command("VNA:FREQ:START 1000000000") # set start frequency at 1 ghz
	send_SCPI_command("VNA:FREQ:STOP 6000000000") # set stop freq at 6 ghz

func VNA_frequency_sweep(): # Tells the VNA to take a sweep and stores the output into a file
	send_SCPI_command("VNA:ACQ:SINGLE TRUE")
	var sweep_done = false
	while (!sweep_done):
		send_SCPI_command("VNA:ACQ:FIN?")
		await get_tree().create_timer(0.5).timeout
		if(response == "TRUE"):
			sweep_done = true
	send_SCPI_command("VNA:TRAC:TOUCHSTONE? S11")
	await get_tree().create_timer(0.5).timeout
	var scan_file_path = OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP).path_join("scans").path_join("scan.s1p")
	var scan_file = FileAccess.open(scan_file_path,FileAccess.WRITE)
	if(scan_file):
		scan_file.store_string(response)
