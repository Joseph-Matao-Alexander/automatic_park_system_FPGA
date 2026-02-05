# FPGA-Based Smart Parking Management System

An automated, real-time parking control system developed in **VHDL** and implemented on the **Nexys A7-100T (Artix-7) FPGA**. This project demonstrates parallel processing capabilities for security, sensing, and user feedback in an industrial automation context.



## 🚀 Key Features
* **Dual-Mode Entry Control:** Supports both Manual (Password-protected via switches) and Automatic (Sensor-triggered) entry protocols.
* **Real-Time Monitoring:** Integrated **ILA (Integrated Logic Analyzer)** for on-chip signal debugging.
* **User Interface:** 7-segment display multiplexing for status messages ("OPEN", "FULL", "TRUE", "FALSE") and car counting.
* **Auditory Feedback:** PWM-based buzzer system playing programmed "Mario" melodies for successful or failed access.
* **High-Speed Processing:** Operating at a 100MHz clock frequency with zero timing slack (WNS > 0).

## 🛠 Tech Stack & Tools
* **Hardware:** Nexys A7-100T (Xilinx Artix-7 FPGA).
* **Language:** VHDL.
* **Software:** Xilinx Vivado (Synthesis, Implementation, and STA).
* **Debugging:** Vivado Logic Analyzer (ILA).

## 📂 Project Structure
* `/src/`: VHDL source files (FSM logic, clock dividers, 7-segment control).
* `/docs/`: Technical reports (`SUNUM.pdf`, `automatik_park_sistemi_raporu.pdf`) and code explanations.
* `Demo_Video.mov`: A video demonstration of the hardware in action.

## 📊 System Architecture
The system utilizes a Finite State Machine (FSM) to handle concurrent processes:
1.  **Entry Logic:** Validates the 4-bit switch password (default: `1010`) or detects infrared sensor triggers.
2.  **Capacity Management:** Tracks vehicle count (Max: 16) and prevents entry when the lot is full.
3.  **Visual Multiplexing:** High-speed switching between 7-segment anodes to display human-readable text.



[Image of 7-segment display multiplexing diagram]


## 🎓 Academic Context
Developed as a Final Project for the **Advanced Digital Design** course at **Marmara University**, Electrical and Electronics Engineering department. This project showcases the transition from simple microcontroller logic to high-performance, parallel FPGA architecture.