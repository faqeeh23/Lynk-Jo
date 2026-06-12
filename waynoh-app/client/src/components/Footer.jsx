import React, { useState } from 'react';
import { Link } from 'react-router-dom';
import { FaWhatsapp, FaFacebookF, FaInstagram } from 'react-icons/fa';
import './Footer.css';
import ReportIssueModal from './ReportIssueModal';

const Footer = () => {
  const [isReportModalOpen, setIsReportModalOpen] = useState(false);
  const year = new Date().getFullYear();

  return (
    <footer className="footer">
      <div className="footer__container container">

        {/* Brand */}
        <div className="footer__content">
          <h3 className="footer__title">lynk لينك</h3>
          <p className="footer__description">
            أكبر محرك بحث للمنتجات في الأردن
          </p>
        </div>

        {/* Contact (بديل النشرة البريدية) */}
        <div className="footer__content footer__contact">
          <h3 className="footer__title">تواصل معنا</h3>
          <p className="footer__description">
            تواصل معنا مباشرة لأي استفسار أو دعم
          </p>

          <a
            href="https://wa.me/962789132084"
            target="_blank"
            rel="noopener noreferrer"
            className="footer__whatsapp"
          >
            <FaWhatsapp />
            <span>تواصل عبر واتساب</span>
          </a>
        </div>

        {/* Quick links */}
        <div className="footer__content">
          <h3 className="footer__title">روابط سريعة</h3>
          <ul className="footer__links">
            <li><Link to="/about" className="footer__link">من نحن</Link></li>
            <li><button onClick={() => setIsReportModalOpen(true)} className="footer__link" style={{ background: 'none', border: 'none', padding: 0, cursor: 'pointer', fontFamily: 'inherit' }}>بلغ عن مشكلة</button></li>
            <li><Link to="/faq" className="footer__link">الأسئلة الشائعة</Link></li>
            <li><Link to="/privacy" className="footer__link">سياسة الخصوصية</Link></li>
          </ul>
        </div>

        {/* Social */}
        <div className="footer__content">
          <h3 className="footer__title">تابعنا</h3>
          <div className="footer__social">
            <a
              href="https://www.instagram.com/lynk.jo"
              target="_blank"
              rel="noopener noreferrer"
              aria-label="Instagram"
              className="footer__social-link"
            >
              <FaInstagram />
            </a>

            <a
              href="https://www.facebook.com/share/18FsfS1Jeu/?mibextid=wwXIfr"
              target="_blank"
              rel="noopener noreferrer"
              aria-label="Facebook"
              className="footer__social-link"
            >
              <FaFacebookF />
            </a>
          </div>
        </div>
      </div>

      <p className="footer__copy">
        © {year} lynk لينك. جميع الحقوق محفوظة
      </p>

      <ReportIssueModal
        isOpen={isReportModalOpen}
        onClose={() => setIsReportModalOpen(false)}
      />
    </footer>
  );
};

export default Footer;
