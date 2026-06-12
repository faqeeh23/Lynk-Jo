import smtplib
from email.mime.text import MIMEText
from email.mime.multipart import MIMEMultipart
from config import settings
import logging

def send_welcome_email(to_email: str, user_name: str):
    """
    Sends a welcome email to the new user using SMTP.
    """
    if not settings.SMTP_USER or not settings.SMTP_PASSWORD:
        logging.warning("[EMAIL] SMTP credentials not set. Skipping welcome email.")
        return

    try:
        subject = "مرحباً بك في لينك! (Lynk)"
        
        # HTML Content
        html_content = f"""
        <div dir="rtl" style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; padding: 20px; border: 1px solid #eee; border-radius: 10px;">
            <div style="text-align: center; margin-bottom: 20px;">
                <h1 style="color: #4A70A9;">أهلاً بك في لينك! 👋</h1>
            </div>
            <p style="font-size: 16px; color: #333;">
                مرحباً <strong>{user_name}</strong>،
            </p>
            <p style="font-size: 16px; color: #333;">
                يسعدنا انضمامك إلى مجتمع لينك (Lynk). لقد تم إنشاء حسابك بنجاح!
            </p>
            <p style="font-size: 16px; color: #333;">
                يمكنك الآن استكشاف آلاف المتاجر والمنتجات، ومتابعة آخر العروض المتاحة في مدينتك.
            </p>
            <div style="text-align: center; margin-top: 30px;">
                <a href="https://lynkjo.com" style="background-color: #4A70A9; color: white; padding: 10px 20px; text-decoration: none; border-radius: 5px; font-weight: bold;">تصفح الآن</a>
            </div>
            <hr style="margin-top: 30px; border: none; border-top: 1px solid #eee;">
            <p style="font-size: 12px; color: #888; text-align: center;">
                إذا لم تقم بإنشاء هذا الحساب، يرجى تجاهل هذا البريد الإلكتروني.
            </p>
        </div>
        """

        msg = MIMEMultipart()
        msg['From'] = settings.SMTP_FROM_EMAIL
        msg['To'] = to_email
        msg['Subject'] = subject
        msg.attach(MIMEText(html_content, 'html'))

        logging.info(f"Attempting to send welcome email to {to_email}...")
        with smtplib.SMTP(settings.SMTP_SERVER, settings.SMTP_PORT) as server:
            server.set_debuglevel(1)
            server.starttls()
            server.login(settings.SMTP_USER, settings.SMTP_PASSWORD)
            server.send_message(msg)
            
        logging.info(f"[EMAIL] Welcome email sent to {to_email}")
        print(f"SUCCESS: Welcome email sent to {to_email}")

    except Exception as e:
        logging.error(f"[EMAIL] Failed to send welcome email to {to_email}: {e}")
        # Silently fail - email is non-critical

def send_reset_code_email(to_email: str, code: str):
    """
    Sends a 6-digit password reset code to the user.
    """
    if not settings.SMTP_USER or not settings.SMTP_PASSWORD:
        logging.warning("[EMAIL] SMTP credentials not set. Skipping reset code email.")
        return

    try:
        subject = "رمز إعادة تعيين كلمة المرور - لينك (Lynk)"
        
        # HTML Content
        html_content = f"""
        <div dir="rtl" style="font-family: 'Cairo', Arial, sans-serif; max-width: 600px; margin: 0 auto; padding: 20px; border: 1px solid #eee; border-radius: 10px; background-color: #f9f9f9;">
            <div style="text-align: center; margin-bottom: 20px;">
                <h2 style="color: #4A70A9;">إعادة تعيين كلمة المرور 🔒</h2>
            </div>
            <p style="font-size: 16px; color: #333;">
                مرحباً،
            </p>
            <p style="font-size: 16px; color: #333;">
                لقد تلقينا طلباً لإعادة تعيين كلمة المرور الخاصة بحسابك في <strong>لينك (Lynk)</strong>.
            </p>
            <p style="font-size: 16px; color: #333;">
                استخدم الرمز التالي لإكمال العملية:
            </p>
            
            <div style="text-align: center; margin: 30px 0;">
                <span style="font-size: 32px; font-weight: bold; letter-spacing: 5px; color: #4A70A9; background: #fff; padding: 10px 20px; border-radius: 8px; border: 2px dashed #4A70A9;">{code}</span>
            </div>

            <p style="font-size: 14px; color: #555;">
                هذا الرمز صالح لمدة <strong>15 دقيقة</strong> فقط.
            </p>
            
            <hr style="margin-top: 30px; border: none; border-top: 1px solid #eee;">
            <p style="font-size: 12px; color: #888; text-align: center;">
                إذا لم تطلب هذا الرمز، يرجى تجاهل هذه الرسالة، وحسابك في أمان.
            </p>
        </div>
        """

        msg = MIMEMultipart()
        msg['From'] = settings.SMTP_FROM_EMAIL
        msg['To'] = to_email
        msg['Subject'] = subject
        msg.attach(MIMEText(html_content, 'html'))

        logging.info(f"Attempting to send reset code to {to_email}...")
        with smtplib.SMTP(settings.SMTP_SERVER, settings.SMTP_PORT) as server:
            server.set_debuglevel(1)
            server.starttls()
            server.login(settings.SMTP_USER, settings.SMTP_PASSWORD)
            server.send_message(msg)
            
        logging.info(f"[EMAIL] Reset code sent to {to_email}")
        print(f"SUCCESS: Reset code sent to {to_email}")

    except Exception as e:
        logging.error(f"[EMAIL] Failed to send reset code to {to_email}: {e}")
        print(f"ERROR: Email failure: {e}")

def send_verification_code_email(to_email: str, code: str):
    """
    Sends a 6-digit verification code for signup email confirmation.
    """
    if not settings.SMTP_USER or not settings.SMTP_PASSWORD:
        logging.warning("[EMAIL] SMTP credentials not set. Skipping verification code email.")
        return

    try:
        subject = "رمز التحقق من البريد الإلكتروني - لينك (Lynk)"
        
        html_content = f"""
        <div dir="rtl" style="font-family: 'Cairo', Arial, sans-serif; max-width: 600px; margin: 0 auto; padding: 20px; border: 1px solid #eee; border-radius: 10px; background-color: #f9f9f9;">
            <div style="text-align: center; margin-bottom: 20px;">
                <h2 style="color: #4A70A9;">تأكيد البريد الإلكتروني ✉️</h2>
            </div>
            <p style="font-size: 16px; color: #333;">
                مرحباً،
            </p>
            <p style="font-size: 16px; color: #333;">
                شكراً لتسجيلك في <strong>لينك (Lynk)</strong>! لإكمال عملية التسجيل، يرجى إدخال الرمز التالي:
            </p>
            
            <div style="text-align: center; margin: 30px 0;">
                <span style="font-size: 32px; font-weight: bold; letter-spacing: 5px; color: #4A70A9; background: #fff; padding: 10px 20px; border-radius: 8px; border: 2px dashed #4A70A9;">{code}</span>
            </div>

            <p style="font-size: 14px; color: #555;">
                هذا الرمز صالح لمدة <strong>15 دقيقة</strong> فقط.
            </p>
            
            <hr style="margin-top: 30px; border: none; border-top: 1px solid #eee;">
            <p style="font-size: 12px; color: #888; text-align: center;">
                إذا لم تطلب هذا الرمز، يرجى تجاهل هذه الرسالة.
            </p>
        </div>
        """

        msg = MIMEMultipart()
        msg['From'] = settings.SMTP_FROM_EMAIL
        msg['To'] = to_email
        msg['Subject'] = subject
        msg.attach(MIMEText(html_content, 'html'))

        logging.info(f"Attempting to send verification code to {to_email}...")
        with smtplib.SMTP(settings.SMTP_SERVER, settings.SMTP_PORT) as server:
            server.set_debuglevel(1)
            server.starttls()
            server.login(settings.SMTP_USER, settings.SMTP_PASSWORD)
            server.send_message(msg)
            
        logging.info(f"[EMAIL] Verification code sent to {to_email}")
        print(f"SUCCESS: Verification code sent to {to_email}")

    except Exception as e:
        logging.error(f"[EMAIL] Failed to send verification code to {to_email}: {e}")
        print(f"ERROR: Email failure: {e}")
