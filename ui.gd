extends Control

#SCPI information
const SCPI_HOST : String = "127.0.0.1"
const SCPI_PORT : int = 19542 # default value is 19542, can be set in libreVNA-GUI

var SCPI_stream : StreamPeerTCP = StreamPeerTCP.new()
var SCPI_status : int

signal RequestTOFReading()

var available_stream_bytes : int = 0
var response : String
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	#Check to make sure the port was successfully connected to
	SCPI_status = SCPI_stream.connect_to_host(SCPI_HOST,SCPI_PORT)
	if(SCPI_status != OK):
		print("error connecting to ", SCPI_HOST, ":", SCPI_PORT)
	else:
		print("successfully connected to ", SCPI_HOST, ":", SCPI_PORT)

	# wait until we are actually connected to the VNA
	while(SCPI_stream.get_status() == StreamPeerTCP.STATUS_CONNECTING):
		SCPI_stream.poll() 
		await get_tree().process_frame # need to wait for the next frame or the whole thing crashes
	send_SCPI_command("IDN?") # ask what the device is

func send_SCPI_command(cmd : String):
	SCPI_status = SCPI_stream.get_status()
	if(SCPI_stream.get_status() != StreamPeerTCP.STATUS_CONNECTED):
		print("not connected to VNA")
		print(SCPI_stream.get_status())
		return
	SCPI_status = SCPI_stream.put_data((cmd + "\n").to_ascii_buffer())
	if(SCPI_status != OK):
		print("error sending data")
	#else:
		#print("all good gng")
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	SCPI_stream.poll()
	available_stream_bytes = SCPI_stream.get_available_bytes()
	if(available_stream_bytes > 0):
		response = SCPI_stream.get_utf8_string(available_stream_bytes).strip_edges()
		print(response)
	set_process(false)


func _on_calibration_pressed() -> void:
	send_SCPI_command("*IDN?") # ask what the device is
	send_SCPI_command("VNA:FREQ:START 1000000000") # set start frequency at 1 ghz
	send_SCPI_command("VNA:FREQ:START?") # confirm proper start frequency
	send_SCPI_command("VNA:FREQ:STOP 6000000000") # set stop freq at 6 ghz
	send_SCPI_command("VNA:FREQ:STOP?") # confirm proper stop frequency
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

func _on_start_stop_pressed() -> void:
	RequestTOFReading.emit()
