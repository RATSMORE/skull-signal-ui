// Because GDscript doesn't natively have support for UART
// communication, a C# script to interface with the arduino
// had to be written

using Godot;
using System;
using System.IO.Ports;

public partial class ArduinoHandler : Control
{
	SerialPort ArduinoPort;
	
	bool message_received = false;
	
	// Called when the node enters the scene tree for the first time.
	public override void _Ready()
	{
		ArduinoPort = new SerialPort();
		ArduinoPort.PortName = "COM6";
		ArduinoPort.BaudRate = 9600;
		ArduinoPort.Open();
	}

	// Called every frame. 'delta' is the elapsed time since the previous frame.
	public override void _Process(double delta)
	{
		if (!ArduinoPort.IsOpen)
		{
			//GD.Print("port not opened gng");
			return;
		}
		if(ArduinoPort.BytesToRead > 0)
		{
			string ArduinoMessage = ArduinoPort.ReadExisting();
			GD.Print(ArduinoMessage);
		}
		
	}
	private void _on_control_request_tof_reading()
	{
		// GD.Print("TOF: ");
		ArduinoPort.Write("TOF");
	}
	private void _on_control_move_gantry()
	{
		GD.Print("gantry:");
		ArduinoPort.Write("move_gantry");
	}
}
