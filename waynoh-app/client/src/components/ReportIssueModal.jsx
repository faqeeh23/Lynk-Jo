import React, { useState } from 'react';
import { FaTimes, FaBug, FaUserShield, FaLightbulb, FaCommentDots, FaPaperPlane } from 'react-icons/fa';
import Swal from 'sweetalert2';
import { buildApiUrl } from '../api';
import './ReportIssueModal.css';
import { getSession } from '../session';

const ReportIssueModal = ({ isOpen, onClose }) => {
    const [formData, setFormData] = useState({
        type: 'bug',
        description: '',
        contact_info: ''
    });
    const [loading, setLoading] = useState(false);

    if (!isOpen) return null;

    const handleSubmit = async (e) => {
        e.preventDefault();
        if (!formData.description.trim()) {
            Swal.fire('تنبيه', 'يرجى وصف المشكلة', 'warning');
            return;
        }

        setLoading(true);
        try {
            const user = getSession();

            // Auto-collect contact info
            let autoContact = 'Guest User';
            if (user) {
                autoContact = `Name: ${user.name || 'N/A'}, Email: ${user.email || 'N/A'}, Phone: ${user.phone || 'N/A'}`;
            }

            const payload = {
                ...formData,
                contact_info: autoContact,
                user_id: user ? (user.uid || user.localId) : null,
                url: window.location.href,
                user_agent: navigator.userAgent
            };

            const res = await fetch(buildApiUrl('/support/report'), {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json'
                },
                body: JSON.stringify(payload)
            });

            if (res.ok) {
                Swal.fire({
                    icon: 'success',
                    title: 'تم الإرسال بنجاح',
                    text: 'شكراً لملاحظتك! سنقوم بمراجعتها قريباً.',
                    confirmButtonColor: '#202644'
                });
                setFormData({ type: 'bug', description: '', contact_info: '' });
                onClose();
            } else {
                throw new Error('Failed to send report');
            }
        } catch (error) {
            console.error(error);
            Swal.fire('خطأ', 'حدث خطأ أثناء الإرسال، حاول لاحقاً', 'error');
        } finally {
            setLoading(false);
        }
    };

    return (
        <div className="report-modal-overlay" onClick={onClose}>
            <div className="report-modal-content" onClick={e => e.stopPropagation()}>
                <div className="report-modal-header">
                    <h3><FaUserShield /> الدعم الفني والإبلاغ</h3>
                    <button className="close-btn" onClick={onClose}><FaTimes /></button>
                </div>

                <form onSubmit={handleSubmit} className="report-form">
                    <div className="form-group">
                        <label>نوع البلاغ</label>
                        <div className="type-options">
                            <button
                                type="button"
                                className={`type-btn ${formData.type === 'bug' ? 'active' : ''}`}
                                onClick={() => setFormData({ ...formData, type: 'bug' })}
                            >
                                <FaBug /> خطأ تقني
                            </button>
                            <button
                                type="button"
                                className={`type-btn ${formData.type === 'account' ? 'active' : ''}`}
                                onClick={() => setFormData({ ...formData, type: 'account' })}
                            >
                                <FaUserShield /> حسابي
                            </button>
                            <button
                                type="button"
                                className={`type-btn ${formData.type === 'suggestion' ? 'active' : ''}`}
                                onClick={() => setFormData({ ...formData, type: 'suggestion' })}
                            >
                                <FaLightbulb /> اقتراح
                            </button>
                            <button
                                type="button"
                                className={`type-btn ${formData.type === 'other' ? 'active' : ''}`}
                                onClick={() => setFormData({ ...formData, type: 'other' })}
                            >
                                <FaCommentDots /> أخرى
                            </button>
                        </div>
                    </div>

                    <div className="form-group">
                        <label>وصف المشكلة / الاقتراح <span className="required">*</span></label>
                        <textarea
                            rows="4"
                            placeholder="اشرح لنا ما حدث بالتفصيل..."
                            value={formData.description}
                            onChange={e => setFormData({ ...formData, description: e.target.value })}
                            required
                        ></textarea>
                    </div>

                    <button type="submit" className="submit-report-btn" disabled={loading}>
                        {loading ? 'جاري الإرسال...' : <><FaPaperPlane /> إرسال</>}
                    </button>
                </form>
            </div>
        </div>
    );
};

export default ReportIssueModal;
