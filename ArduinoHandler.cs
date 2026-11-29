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
	bool initial = true;
	bool paused = true;
	
	// Called when the node enters the scene tree for the first time.
	public override void _Ready()
	{
		ArduinoPort = new SerialPort();
		ArduinoPort.PortName = "COM5";
		ArduinoPort.BaudRate = 115200;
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
			string ArduinoMessage = ArduinoPort.ReadExisting().Trim();
			GD.Print(ArduinoMessage);
			if(ArduinoMessage == "2")
			{
				ArduinoPort.Write("Z"); // pause
				paused = true;
			}
		}
	}
	private void _on_control_request_tof_reading()
	{
		// GD.Print("TOF: ");
		ArduinoPort.Write("TOF");
	}
	private async void _on_control_move_gantry(String direction, String duration)
	{
		// need to calculate the required movement, and then call the needed uart commands
		// GD.Print("gantry:");
		ArduinoPort.Write(direction);
		ArduinoPort.Write(duration);
		ArduinoPort.Write("c\n");
		// await ToSignal(GetTree().CreateTimer(0.5), SceneTreeTimer.SignalName.Timeout);
		//if (initial == true)
		//{
		//	ArduinoPort.Write("c\n"); // first scan, so start the cycle
		//	initial = false;
		//	paused = false;
		//} else if (initial == false && paused){
		//	ArduinoPort.Write("z\n"); // resume call
		//}
		// await ToSignal(GetTree().CreateTimer(0.5), SceneTreeTimer.SignalName.Timeout);
	}
}
