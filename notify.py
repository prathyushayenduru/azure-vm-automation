
import os
import smtplib
from email.message import EmailMessage

smtp_server = os.environ["SMTP_SERVER"]
smtp_port = int(os.environ.get("SMTP_PORT", "465"))
smtp_user = os.environ["SMTP_USER"]
smtp_pass = os.environ["SMTP_PASS"]

sender = smtp_user
recipients = os.environ["MAIL_TO"].split(",")

message = EmailMessage()
message["Subject"] = os.environ["MAIL_SUBJECT"]
message["From"] = sender
message["To"] = recipients
message.set_content(os.environ["MAIL_BODY"])

if smtp_port == 465:
    with smtplib.SMTP_SSL(smtp_server, smtp_port) as server:
        server.login(smtp_user, smtp_pass)
        server.send_message(message)
else:
    with smtplib.SMTP(smtp_server, smtp_port) as server:
        server.starttls()
        server.login(smtp_user, smtp_pass)
        server.send_message(message)

print("Email notification sent successfully.")

