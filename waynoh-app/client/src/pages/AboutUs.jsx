import React, { useState, useEffect, useContext } from 'react';
import { FaCode, FaLaptopCode, FaRocket, FaLinkedin, FaBrain, FaDatabase } from 'react-icons/fa';
import './AboutUs.css';
import { DataContext } from '../contexts/DataContext';
import { buildApiUrl } from '../api';

const AboutUs = () => {
    const { appInfo } = useContext(DataContext);
    const [team, setTeam] = useState([]);
    const [loading, setLoading] = useState(true);

    // Get localized About Us content from appInfo
    const aboutContent = appInfo['about_us'] || {
        name_ar: "عقول تبني المستقبل",
        description_ar: "نحن مجموعة من المطورين الشغوفين، اجتمعنا لتقديم تجربة تسوق رقمية تجمع بين الذكاء البرمجي والتصميم العصري."
    };

    // Scroll to top when page loads
    useEffect(() => {
        window.scrollTo({ top: 0, behavior: 'smooth' });

        const fetchTeam = async () => {
            try {
                const res = await fetch(buildApiUrl('/support/team'));
                if (res.ok) {
                    const data = await res.json();
                    setTeam(data.team || []);
                }
            } catch (err) {
                console.error("Team fetch failed:", err);
            } finally {
                setLoading(false);
            }
        };

        fetchTeam();
    }, []);

    // Icon mapping helper
    const getIcon = (role) => {
        const r = role.toLowerCase();
        if (r.includes('ai')) return <FaBrain />;
        if (r.includes('database') || r.includes('backend')) return <FaDatabase />;
        return <FaLaptopCode />;
    };

    return (
        <section className="about-section" dir="rtl">
            {/* رأس الصفحة */}
            <div className="about-header">
                <div className="badge-about">فريقنا المبدع</div>
                <h1>
                    {aboutContent.name_ar.split(' ').map((word, i) => (
                        i === aboutContent.name_ar.split(' ').length - 1 
                        ? <span key={i} className="gradient-text">{word}</span> 
                        : word + ' '
                    ))}
                </h1>
                <p>{aboutContent.description_ar}</p>
            </div>

            {/* بطاقات الفريق */}
            <div className="team-grid">
                {loading ? (
                    // Skeleton loading
                    Array(3).fill(0).map((_, i) => (
                        <div key={i} className="dev-card skeleton">
                            <div className="card-banner skeleton-pulse" style={{ background: '#eee' }}></div>
                            <div className="dev-avatar skeleton-pulse" style={{ background: '#ddd' }}></div>
                            <div className="dev-info" style={{ padding: '20px' }}>
                                <div className="skeleton-pulse" style={{ height: '20px', width: '60%', margin: '0 auto 10px', borderRadius: '4px' }}></div>
                                <div className="skeleton-pulse" style={{ height: '14px', width: '40%', margin: '0 auto 15px', borderRadius: '4px' }}></div>
                                <div className="skeleton-pulse" style={{ height: '12px', width: '80%', margin: '0 auto 5px', borderRadius: '4px' }}></div>
                                <div className="skeleton-pulse" style={{ height: '12px', width: '70%', margin: '0 auto', borderRadius: '4px' }}></div>
                            </div>
                        </div>
                    ))
                ) : team.length > 0 ? (
                    team.map((member) => (
                        <div key={member.id} className="dev-card">
                            <div className="card-banner" style={{ background: member.color || '#202644' }}></div>
                            <div className="dev-avatar">
                                {React.cloneElement(getIcon(member.role), { style: { color: member.color || '#202644' } })}
                            </div>

                            <div className="dev-info">
                                <h3>{member.name}</h3>
                                <span className="dev-role">{member.role}</span>
                                <p>{member.description}</p>
                            </div>

                            <div className="dev-socials">
                                {member.linkedin && (
                                    <a href={member.linkedin} target="_blank" rel="noopener noreferrer" className="social-icon">
                                        <FaLinkedin />
                                    </a>
                                )}
                            </div>
                        </div>
                    ))
                ) : (
                    <div className="no-data">لم يتم العثور على أعضاء الفريق.</div>
                )}
            </div>

            {/* قسم الرؤية السريع */}
            <div className="vision-bar">
                <div className="vision-item">
                    <FaRocket className="v-icon" />
                    <span>سرعة فائقة</span>
                </div>
                <div className="vision-item">
                    <FaCode className="v-icon" />
                    <span>كود نظيف</span>
                </div>
            </div>
        </section>
    );
};

export default AboutUs;