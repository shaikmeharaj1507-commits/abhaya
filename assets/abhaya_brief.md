# Abhaya citizen Safety System — User Guide

Welcome to Abhaya. This application is a real-time emergency telemetry interface designed to secure citizens in distress and establish immediate safety coordination loops with family, emergency services, and law enforcement.

---

## 1. Quick Start Guide
*   **Sign Up**: Create an account with your mobile number or email address.
*   **Establish Circle**: Open the **Guardians** tab and register the names and phone numbers of people in your personal safety circle.
*   **System Permissions**: Open the **Permissions** tab and grant **Background Location Access** to ensure precise coordinates can be transmitted during emergencies.

---

## 2. Emergency Trigger Protocol
*   **SOS Activation**: Tap the large central circular **SOS Button** on the dashboard to engage emergency streaming.
*   **Live Stream**: Once active, the system connects directly to the Supabase database to record real-time coordinates, broadcast distress flags, and prepare WebRTC streams.
*   **State Emergency Integration**: The AP Police Emergency (100) and ERSS Central Dispatch (112) helplines are pre-configured to be reached instantly.

---

## 3. Passive Answering Service
*   **Guardian Callbacks**: If a configured guardian dials your number during an active SOS broadcast, the application intercepts the call and answers programmatically.
*   **Ambient Monitoring**: This connects ambient audio streams instantly, allowing your contacts to assess the situation without requiring manual screen interactions.
