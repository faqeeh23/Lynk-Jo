import React, { useEffect } from 'react';
import { FaShieldAlt } from 'react-icons/fa';
import './PrivacyPolicyPage.css';

const PrivacyPolicyPage = () => {
    // Scroll to top when page loads
    useEffect(() => {
        window.scrollTo({ top: 0, behavior: 'smooth' });
    }, []);

    return (
        <div className="privacy-page">
            <div className="privacy-header">
                <FaShieldAlt className="privacy-header-icon" />
                <h1>سياسة الخصوصية</h1>
                <p>نحن ملتزمون بحماية خصوصيتك وبياناتك الشخصية</p>
            </div>

            <div className="privacy-content">
                <div className="privacy-updated">
                    آخر تحديث: فبراير 2026
                </div>

                <section className="privacy-section">
                    <h2>1. مقدمة</h2>
                    <p>
                        مرحباً بك في لينك (Lynk). نحن نقدر ثقتك بنا ونلتزم بحماية خصوصيتك.
                        توضح سياسة الخصوصية هذه كيفية جمع واستخدام وحماية معلوماتك الشخصية
                        عند استخدامك لموقعنا وخدماتنا.
                    </p>
                </section>

                <section className="privacy-section">
                    <h2>2. المعلومات التي نجمعها</h2>
                    <p>نقوم بجمع أنواع مختلفة من المعلومات لتقديم خدماتنا وتحسينها:</p>
                    <ul>
                        <li><strong>معلومات الحساب:</strong> عند إنشاء حساب، نجمع اسمك وبريدك الإلكتروني وكلمة المرور.</li>
                        <li><strong>معلومات الاستخدام:</strong> نجمع معلومات حول كيفية استخدامك للموقع، مثل المنتجات التي تبحث عنها والمتاجر التي تزورها.</li>
                        <li><strong>معلومات الجهاز:</strong> نجمع معلومات تقنية مثل نوع المتصفح ونظام التشغيل وعنوان IP.</li>
                        <li><strong>ملفات تعريف الارتباط (Cookies):</strong> نستخدم ملفات تعريف الارتباط لتحسين تجربتك وتذكر تفضيلاتك.</li>
                    </ul>
                </section>

                <section className="privacy-section">
                    <h2>3. كيف نستخدم معلوماتك</h2>
                    <p>نستخدم المعلومات التي نجمعها للأغراض التالية:</p>
                    <ul>
                        <li>توفير وتحسين خدماتنا</li>
                        <li>تخصيص تجربتك وعرض المنتجات المناسبة لك</li>
                        <li>التواصل معك بخصوص حسابك وخدماتنا</li>
                        <li>حماية أمان موقعنا ومستخدمينا</li>
                        <li>تحليل استخدام الموقع لتحسين الأداء</li>
                    </ul>
                </section>

                <section className="privacy-section">
                    <h2>4. مشاركة المعلومات</h2>
                    <p>
                        نحن لا نبيع أو نشارك معلوماتك الشخصية مع أطراف ثالثة لأغراض تسويقية.
                        قد نشارك معلوماتك فقط في الحالات التالية:
                    </p>
                    <ul>
                        <li>مع مقدمي الخدمات الذين يساعدوننا في تشغيل الموقع</li>
                        <li>للامتثال للقوانين والإجراءات القانونية</li>
                        <li>لحماية حقوقنا وسلامة مستخدمينا</li>
                    </ul>
                </section>

                <section className="privacy-section">
                    <h2>5. حماية البيانات</h2>
                    <p>
                        نتخذ إجراءات أمنية مناسبة لحماية معلوماتك من الوصول غير المصرح به
                        أو التعديل أو الإفشاء أو الإتلاف. تشمل هذه الإجراءات:
                    </p>
                    <ul>
                        <li>تشفير البيانات أثناء النقل باستخدام SSL/TLS</li>
                        <li>تخزين كلمات المرور بشكل مشفر</li>
                        <li>مراجعات أمنية دورية</li>
                    </ul>
                </section>

                <section className="privacy-section">
                    <h2>6. حقوقك</h2>
                    <p>لديك الحقوق التالية فيما يتعلق ببياناتك الشخصية:</p>
                    <ul>
                        <li><strong>الوصول:</strong> يمكنك طلب نسخة من بياناتك الشخصية</li>
                        <li><strong>التصحيح:</strong> يمكنك تحديث أو تصحيح معلوماتك</li>
                        <li><strong>الحذف:</strong> يمكنك طلب حذف حسابك وبياناتك</li>
                        <li><strong>الاعتراض:</strong> يمكنك الاعتراض على استخدام بياناتك لأغراض معينة</li>
                    </ul>
                </section>

                <section className="privacy-section">
                    <h2>7. ملفات تعريف الارتباط (Cookies)</h2>
                    <p>
                        نستخدم ملفات تعريف الارتباط لتحسين تجربتك على موقعنا.
                        يمكنك التحكم في ملفات تعريف الارتباط من خلال إعدادات متصفحك،
                        ولكن تعطيلها قد يؤثر على بعض وظائف الموقع.
                    </p>
                </section>

                <section className="privacy-section">
                    <h2>8. التغييرات على السياسة</h2>
                    <p>
                        قد نقوم بتحديث سياسة الخصوصية هذه من وقت لآخر.
                        سنقوم بإعلامك بأي تغييرات جوهرية عبر البريد الإلكتروني أو إشعار على الموقع.
                    </p>
                </section>

                <section className="privacy-section">
                    <h2>9. اتصل بنا</h2>
                    <p>
                        إذا كانت لديك أي أسئلة حول سياسة الخصوصية هذه،
                        يمكنك التواصل معنا عبر:
                    </p>
                    <ul>
                        <li>واتساب: 0789132084</li>
                        <li>البريد الإلكتروني: info@lynk.jo</li>
                    </ul>
                </section>
            </div>

            <div className="privacy-footer">
                <p>باستخدامك لموقع لينك، فإنك توافق على سياسة الخصوصية هذه.</p>
            </div>
        </div>
    );
};

export default PrivacyPolicyPage;
