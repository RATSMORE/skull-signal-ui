extends Control

@onready var image_texture = $MarginContainer2/Panel/TextureRect

#SCPI information
const SCPI_HOST : String = "127.0.0.1"
const SCPI_PORT : int = 19542 # default value is 19542, can be set in libreVNA-GUI
var SCPI_stream : StreamPeerTCP = StreamPeerTCP.new()
var SCPI_status : int

var helper_file_dir = OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP).path_join("SkullSignal")
var processor_script_dir = helper_file_dir.path_join("most_recent_scan_process.py")
var imaging_script_dir = helper_file_dir.path_join("code_for2D_image.py")


# coordinates for the next scan, these will be passed to movegantry
var scan_pos_x : int = 0
var scan_pos_y : int = 0

# the number of scans per axis, will need to change as tested
var horizontal_resolution : int = 3
var vertical_resolution : int = 3

signal RequestTOFReading() # TODO: Remove TOF functionality
signal MoveGantry() 

var available_stream_bytes : int = 0
var response : String # The string form of the response from the VNA

#var processor_dir = OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP).path_join("School").path_join("Capstone")

func _ready() -> void:
	set_process(false)

func send_SCPI_command(cmd : String):
	SCPI_status = SCPI_stream.get_status()
	if(SCPI_stream.get_status() != StreamPeerTCP.STATUS_CONNECTED):
		print("not connected to VNA")
		print(SCPI_stream.get_status())
		return #end the function early so we don't send any new information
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
	#MoveGantry.emit()
	#for y in range(vertical_resolution):
	#	for x in range(horizontal_resolution):
	#		MoveGantry.emit("d\n","200\n")
	#		await VNA_frequency_sweep(x,y)
	#	MoveGantry.emit("a\n","600\n")
		#MoveGantry.emit("w\n","2\n")

	OS.execute("python",[imaging_script_dir])
	image_texture.texture = ImageTexture.create_from_image(Image.load_from_file(helper_file_dir.path_join("image_2d.png")))

func LibreVNA_calibration(): #TODO load calibration file once connected
	# connecting to the SCPI server (Hosted by LibreVNA-GUI)
	SCPI_status = SCPI_stream.connect_to_host(SCPI_HOST,SCPI_PORT)
	if(SCPI_status != OK):
		print("error connecting to ", SCPI_HOST, ":", SCPI_PORT)
	else:
		print("successfully connected to ", SCPI_HOST, ":", SCPI_PORT)

	while(SCPI_stream.get_status() == StreamPeerTCP.STATUS_CONNECTING): # loop until fully connected
		SCPI_stream.poll()
		await get_tree().process_frame # need to wait for the next frame or the whole thing crashes
	send_SCPI_command("*IDN?") # ask what the device is
	send_SCPI_command("VNA:FREQ:START 1000000000") # set start frequency at 1 ghz
	send_SCPI_command("VNA:FREQ:STOP 6000000000") # set stop freq at 6 ghz
	send_SCPI_command("VNA:CAL:LOAD Nov_11_Cal.cal")
	if response == "FALSE":
		print("error loading calibration file")
	else:
		print("calibrated using file")
	#TODO: calibrate the VNA using a calibration file
	

func VNA_frequency_sweep(x_pos : int, y_pos : int): # Tells the VNA to take a sweep and stores the output into a file
	send_SCPI_command("VNA:ACQ:SINGLE TRUE") # single scan rather than continuous
	var sweep_done = false
	while (!sweep_done):
		send_SCPI_command("VNA:ACQ:FIN?") # polls every half second until the sweep is done
		await get_tree().create_timer(0.5).timeout
		if(response == "TRUE"):
			sweep_done = true
	send_SCPI_command("VNA:TRAC:DATA? S11") # take the contents of the most recent sweep
	await get_tree().create_timer(0.5).timeout
	# TODO: change the directory and file name when saving a scan to the computer
	
	var scan_file_path = helper_file_dir.path_join("raw_scans").path_join("scan_" + str(x_pos) + "_" + str(y_pos))
	var scan_file = FileAccess.open(scan_file_path,FileAccess.WRITE)
	if(scan_file):
		scan_file.store_string(response) # put the sweep data into the file
		scan_file.close()
		OS.execute("python",[processor_script_dir,scan_file_path])
		print(scan_file.get_path().get_file() + " saved to clean file path")
	else:
		print("bad")
	
