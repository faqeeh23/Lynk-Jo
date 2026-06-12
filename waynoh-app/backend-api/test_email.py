import smtplib
from email.mime.text import MIMEText
from config import settings
import sys

def test_smtp():
    print("--- Testing SMTP Configuration ---")
    print(f"Server: {settings.SMTP_SERVER}")
    print(f"Port: {settings.SMTP_PORT}")
    print(f"User: {settings.SMTP_USER}")
    print(f"From: {settings.SMTP_FROM_EMAIL}")
    
    if not settings.SMTP_PASSWORD:
        print("ERROR: Password is missing in configuration!")
        return

    try:
        print("\n1. Connecting to server...")
        server = smtplib.SMTP(settings.SMTP_SERVER, settings.SMTP_PORT)
        server.set_debuglevel(1)  # Enable debug output
        
        print("2. Starting TLS...")
        server.starttls()
        
        print("3. Logging in...")
        server.login(settings.SMTP_USER, settings.SMTP_PASSWORD)
        
        print("4. Sending test email...")
        msg = MIMEText("This is a test email from WAYNOH debug script.")
        msg['Subject'] = "WAYNOH SMTP Test"
        msg['From'] = settings.SMTP_FROM_EMAIL
        msg['To'] = "husseinahmad717@gmail.com" # Send to second Gmail test address
        
        server.send_message(msg)
        print("\nSUCCESS: Email sent successfully!")
        server.quit()
        
    except Exception as e:
        print(f"\nFAILURE: {e}")
        import traceback
        traceback.print_exc()

if __name__ == "__main__":
    test_smtp()
