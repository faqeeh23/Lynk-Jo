import React from 'react';

class ErrorBoundary extends React.Component {
    constructor(props) {
        super(props);
        this.state = {
            hasError: false,
            isChunkError: false,
            error: null
        };
    }

    static getDerivedStateFromError(error) {
        // Check if it's a chunk loading error (happens after new deployments)
        const isChunkError =
            error?.message?.includes('Failed to fetch dynamically imported module') ||
            error?.message?.includes('Loading chunk') ||
            error?.message?.includes('Loading CSS chunk') ||
            error?.message?.includes('Load failed') ||
            error?.message?.includes('Importing a module script failed') ||
            error?.name === 'ChunkLoadError' ||
            error?.message?.includes('module import failed');

        return {
            hasError: true,
            isChunkError,
            error
        };
    }

    componentDidCatch(error, errorInfo) {
        console.error("ErrorBoundary caught an error", error, errorInfo);

        // If it's a chunk error, auto-refresh after a short delay
        if (this.state.isChunkError) {
            // Clear caches
            if ('caches' in window) {
                caches.keys().then(names => {
                    names.forEach(name => caches.delete(name));
                });
            }

            // Auto refresh after 2 seconds
            setTimeout(() => {
                window.location.reload();
            }, 2000);
        }
    }

    handleRefresh = () => {
        if ('caches' in window) {
            caches.keys().then(names => {
                names.forEach(name => caches.delete(name));
            });
        }
        window.location.reload();
    };

    render() {
        if (this.state.hasError) {
            const isChunk = this.state.isChunkError;
            
            return (
                <div style={{
                    display: 'flex',
                    flexDirection: 'column',
                    alignItems: 'center',
                    justifyContent: 'center',
                    minHeight: '100vh',
                    padding: '2rem',
                    background: '#f8fafc',
                    fontFamily: 'Cairo, system-ui, sans-serif',
                    textAlign: 'center',
                    direction: 'rtl'
                }}>
                    <div style={{
                        background: '#ffffff',
                        padding: '3rem 2.5rem',
                        borderRadius: '24px',
                        boxShadow: '0 20px 40px -8px rgba(0,0,0,0.12), 0 8px 16px -4px rgba(0,0,0,0.06)',
                        maxWidth: '420px',
                        width: '100%',
                        position: 'relative',
                        overflow: 'hidden',
                        border: '1px solid #e2e8f0'
                    }}>
                        {/* Decorative background element */}
                        <div style={{
                            position: 'absolute',
                            top: '-50px',
                            right: '-50px',
                            width: '150px',
                            height: '150px',
                            background: isChunk ? 'rgba(37, 99, 235, 0.05)' : 'rgba(220, 38, 38, 0.05)',
                            borderRadius: '50%',
                            zIndex: 0
                        }}></div>
                        
                        <div style={{ position: 'relative', zIndex: 1 }}>
                            {isChunk ? (
                                <div style={{
                                    width: '80px',
                                    height: '80px',
                                    background: '#dbeafe',
                                    color: '#2563eb',
                                    borderRadius: '20px',
                                    display: 'flex',
                                    alignItems: 'center',
                                    justifyContent: 'center',
                                    margin: '0 auto 1.5rem',
                                    boxShadow: '0 8px 16px rgba(37, 99, 235, 0.15)'
                                }}>
                                    <svg width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                                        <path d="M21.5 2v6h-6M2.5 22v-6h6M2 11.5a10 10 0 0 1 18.8-4.3M22 12.5a10 10 0 0 1-18.8 4.3"/>
                                    </svg>
                                </div>
                            ) : (
                                <div style={{
                                    width: '80px',
                                    height: '80px',
                                    background: '#fee2e2',
                                    color: '#dc2626',
                                    borderRadius: '20px',
                                    display: 'flex',
                                    alignItems: 'center',
                                    justifyContent: 'center',
                                    margin: '0 auto 1.5rem',
                                    boxShadow: '0 8px 16px rgba(220, 38, 38, 0.15)',
                                    transform: 'rotate(-5deg)'
                                }}>
                                    <svg width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                                        <path d="M10.29 3.86L1.82 18a2 2 0 0 0 1.71 3h16.94a2 2 0 0 0 1.71-3L13.71 3.86a2 2 0 0 0-3.42 0z"/>
                                        <line x1="12" y1="9" x2="12" y2="13"/>
                                        <line x1="12" y1="17" x2="12.01" y2="17"/>
                                    </svg>
                                </div>
                            )}

                            <h2 style={{
                                fontSize: '1.45rem',
                                color: '#1e293b',
                                marginBottom: '1rem',
                                fontWeight: '800',
                                letterSpacing: '-0.02em'
                            }}>
                                {isChunk ? "تحديث النظام متاح" : "عذراً، حدث خطأ غير متوقع"}
                            </h2>
                            
                            <p style={{
                                color: '#64748b',
                                fontSize: '0.98rem',
                                marginBottom: '2rem',
                                lineHeight: '1.6',
                                fontWeight: '500'
                            }}>
                                {isChunk 
                                    ? "لقد قمنا بإصدار تحديث جديد ومهم للموقع. يتم الآن تحديث الصفحة تلقائياً لضمان حصولك على أفضل وأسرع تجربة." 
                                    : "واجهنا مشكلة تقنية بسيطة تمنع عرض هذه الصفحة بالشكل الصحيح. فريقنا التقني تم إبلاغه بالمشكلة ويعمل على حلها. يرجى إعادة محاولة تحميل الصفحة."}
                            </p>
                            
                            {isChunk && (
                                <div style={{
                                    width: '28px',
                                    height: '28px',
                                    border: '3px solid #e2e8f0',
                                    borderTopColor: '#2563eb',
                                    borderRadius: '50%',
                                    animation: 'spin 1s linear infinite',
                                    margin: '0 auto 1.5rem'
                                }}></div>
                            )}

                            <button
                                onClick={this.handleRefresh}
                                style={{
                                    background: isChunk 
                                        ? 'linear-gradient(135deg, #2563eb, #1d4ed8)' 
                                        : 'linear-gradient(135deg, #202644, #141930)',
                                    color: 'white',
                                    border: 'none',
                                    padding: '1.1rem 2rem',
                                    borderRadius: '14px',
                                    fontSize: '1.05rem',
                                    fontWeight: '700',
                                    cursor: 'pointer',
                                    fontFamily: 'Cairo, sans-serif',
                                    boxShadow: isChunk 
                                        ? '0 6px 20px rgba(37, 99, 235, 0.3)' 
                                        : '0 6px 20px rgba(32, 38, 68, 0.3)',
                                    width: '100%',
                                    transition: 'all 0.2s cubic-bezier(0.4, 0, 0.2, 1)',
                                    display: 'flex',
                                    alignItems: 'center',
                                    justifyContent: 'center',
                                    gap: '10px'
                                }}
                                onMouseOver={(e) => {
                                    e.currentTarget.style.transform = 'translateY(-2px)';
                                    e.currentTarget.style.boxShadow = isChunk 
                                        ? '0 8px 25px rgba(37, 99, 235, 0.4)' 
                                        : '0 10px 25px rgba(32, 38, 68, 0.45)';
                                }}
                                onMouseOut={(e) => {
                                    e.currentTarget.style.transform = 'translateY(0)';
                                    e.currentTarget.style.boxShadow = isChunk 
                                        ? '0 6px 20px rgba(37, 99, 235, 0.3)' 
                                        : '0 6px 20px rgba(32, 38, 68, 0.3)';
                                }}
                            >
                                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.5" strokeLinecap="round" strokeLinejoin="round">
                                    <path d="M21.5 2v6h-6M2.5 22v-6h6M2 11.5a10 10 0 0 1 18.8-4.3M22 12.5a10 10 0 0 1-18.8 4.3"/>
                                </svg>
                                {isChunk ? "تحديث الآن" : "إعادة تحميل الصفحة"}
                            </button>
                            <style>{`@keyframes spin { to { transform: rotate(360deg); } }`}</style>
                        </div>
                    </div>
                </div>
            );
        }

        return this.props.children;
    }
}

export default ErrorBoundary;
