import React, { useState, useEffect } from 'react';
import { FaChevronDown, FaChevronUp, FaQuestionCircle } from 'react-icons/fa';
import './FAQPage.css';

const faqData = [
    {
        category: 'عام',
        questions: [
            {
                q: 'ما هو لينك؟',
                a: 'لينك هو أكبر محرك بحث للمنتجات في الأردن. يتيح لك البحث عن المنتجات من مختلف المتاجر المحلية والإلكترونية في مكان واحد.'
            },
            {
                q: 'كيف يعمل لينك؟',
                a: 'لينك يجمع المنتجات من المتاجر المختلفة ويعرضها لك في مكان واحد. يمكنك البحث عن المنتجات باستخدام الكلمات المفتاحية أو حتى بالصور!'
            },
            {
                q: 'هل لينك مجاني للاستخدام؟',
                a: 'نعم! استخدام لينك للبحث عن المنتجات وتصفح المتاجر مجاني تماماً.'
            }
        ]
    },
    {
        category: 'الحساب',
        questions: [
            {
                q: 'كيف أنشئ حساب في لينك؟',
                a: 'يمكنك إنشاء حساب بالضغط على "تسجيل" في الأعلى، ثم إدخال بريدك الإلكتروني وكلمة المرور. يمكنك أيضاً التسجيل باستخدام حساب جوجل.'
            },
            {
                q: 'نسيت كلمة المرور، ماذا أفعل؟',
                a: 'في صفحة تسجيل الدخول، اضغط على "نسيت كلمة المرور" وسنرسل لك رابط لإعادة تعيين كلمة المرور على بريدك الإلكتروني.'
            },
            {
                q: 'كيف أعدل معلومات حسابي؟',
                a: 'اذهب إلى صفحة الملف الشخصي من خلال الضغط على اسمك في الأعلى، ثم اضغط على "تعديل الملف الشخصي".'
            }
        ]
    },
    {
        category: 'البحث والمنتجات',
        questions: [
            {
                q: 'كيف أبحث عن منتج؟',
                a: 'استخدم شريط البحث في الأعلى وأدخل اسم المنتج أو الفئة التي تبحث عنها. يمكنك أيضاً استخدام البحث بالصور!'
            },
            {
                q: 'ما هو البحث بالصور؟',
                a: 'البحث بالصور يتيح لك رفع صورة لمنتج تريده، وسيقوم لينك بإيجاد منتجات مشابهة من المتاجر المختلفة باستخدام الذكاء الاصطناعي.'
            },
            {
                q: 'كيف أضيف منتج للمفضلة؟',
                a: 'اضغط على أيقونة القلب ❤️ على أي منتج لإضافته إلى قائمة المفضلة الخاصة بك.'
            }
        ]
    },
    {
        category: 'المتاجر',
        questions: [
            {
                q: 'كيف أتابع متجراً؟',
                a: 'اذهب إلى صفحة المتجر واضغط على زر "متابعة". ستظهر لك تحديثات المتجر في قسم المتاجر المتابعة في ملفك الشخصي.'
            },
            {
                q: 'كيف أتواصل مع متجر؟',
                a: 'يمكنك التواصل مع المتجر عبر معلومات الاتصال الموجودة في صفحة المتجر، أو عبر زر المحادثة إذا كان متاحاً.'
            },
            {
                q: 'كيف أضيف متجري على لينك؟',
                a: 'تواصل معنا عبر واتساب أو البريد الإلكتروني وسنساعدك في إضافة متجرك على منصتنا.'
            }
        ]
    },
    {
        category: 'الدفع والشراء',
        questions: [
            {
                q: 'هل أشتري المنتجات من لينك مباشرة؟',
                a: 'لا، لينك هو محرك بحث يربطك بالمتاجر. عملية الشراء تتم مباشرة مع المتجر الذي يبيع المنتج.'
            },
            {
                q: 'كيف أعرف إذا المتجر موثوق؟',
                a: 'نعرض تقييمات ومراجعات المتاجر من المستخدمين الآخرين. كما نتحقق من المتاجر قبل إضافتها على المنصة.'
            }
        ]
    },
    {
        category: 'المشاكل والدعم',
        questions: [
            {
                q: 'وجدت مشكلة في الموقع، كيف أبلغ عنها؟',
                a: 'يمكنك الإبلاغ عن أي مشكلة عبر صفحة "بلّغ عن مشكلة" أو التواصل معنا مباشرة عبر واتساب.'
            },
            {
                q: 'كيف أتواصل مع فريق لينك؟',
                a: 'يمكنك التواصل معنا عبر واتساب، البريد الإلكتروني، أو عبر حساباتنا على مواقع التواصل الاجتماعي.'
            }
        ]
    }
];

const FAQPage = () => {
    const [faqs, setFaqs] = useState([]);
    const [loading, setLoading] = useState(true);
    const [openItems, setOpenItems] = useState({});

    // Scroll to top when page loads
    useEffect(() => {
        window.scrollTo({ top: 0, behavior: 'smooth' });
        
        const fetchFaqs = async () => {
            try {
                const res = await fetch(buildApiUrl('/support/faq'));
                if (res.ok) {
                    const data = await res.json();
                    setFaqs(data.faqs || []);
                }
            } catch (err) {
                console.error("FAQ fetch failed:", err);
            } finally {
                setLoading(false);
            }
        };

        fetchFaqs();
    }, []);

    const toggleItem = (categoryIndex, questionIndex) => {
        const key = `${categoryIndex}-${questionIndex}`;
        setOpenItems(prev => ({
            ...prev,
            [key]: !prev[key]
        }));
    };

    return (
        <div className="faq-page">
            <div className="faq-header">
                <FaQuestionCircle className="faq-header-icon" />
                <h1>الأسئلة الشائعة</h1>
                <p>إجابات على أكثر الأسئلة شيوعاً حول استخدام لينك</p>
            </div>

            <div className="faq-content">
                {loading ? (
                    // Skeleton loading state
                    Array(3).fill(0).map((_, catIdx) => (
                        <div key={catIdx} className="faq-category skeleton">
                            <div className="skeleton-pulse" style={{ height: '24px', width: '120px', marginBottom: '16px', borderRadius: '4px' }}></div>
                            <div className="questions-list">
                                {Array(3).fill(0).map((_, qIdx) => (
                                    <div key={qIdx} className="faq-item skeleton">
                                        <div className="skeleton-pulse" style={{ height: '50px', width: '100%', borderRadius: '12px' }}></div>
                                    </div>
                                ))}
                            </div>
                        </div>
                    ))
                ) : faqs.length > 0 ? (
                    faqs.map((category, catIndex) => (
                        <div key={catIndex} className="faq-category">
                            <h2 className="category-title">{category.category}</h2>
                            <div className="questions-list">
                                {category.questions.map((item, qIndex) => {
                                    const isOpen = openItems[`${catIndex}-${qIndex}`];
                                    return (
                                        <div key={qIndex} className={`faq-item ${isOpen ? 'open' : ''}`}>
                                            <button
                                                className="faq-question"
                                                onClick={() => toggleItem(catIndex, qIndex)}
                                            >
                                                <span>{item.q}</span>
                                                {isOpen ? <FaChevronUp /> : <FaChevronDown />}
                                            </button>
                                            {isOpen && (
                                                <div className="faq-answer">
                                                    <p>{item.a}</p>
                                                </div>
                                            )}
                                        </div>
                                    );
                                })}
                            </div>
                        </div>
                    ))
                ) : (
                    <div className="no-data">لا توجد أسئلة شائعة حالياً.</div>
                )}
            </div>

            <div className="faq-footer">
                <h3>لم تجد إجابة سؤالك؟</h3>
                <p>تواصل معنا مباشرة وسنسعد بمساعدتك!</p>
                <a href="https://wa.me/962789132084" className="contact-btn">
                    تواصل عبر واتساب
                </a>
            </div>
        </div>
    );
};

export default FAQPage;
