import React from 'react';
import './Wizard.css';

export default function Wizard({ steps, currentStep, onStepClick, children }) {
    return (
        <div className="wizard-container">
            <div className="wizard-stepper">
                {steps.map((step, index) => (
                    <div 
                        key={index} 
                        className={`step-item ${index <= currentStep ? 'active' : ''} ${index === currentStep ? 'current' : ''}`}
                        onClick={() => index < currentStep && onStepClick(index)}
                    >
                        <div className="step-circle">{index + 1}</div>
                        <span className="step-label">{step.title}</span>
                        {index < steps.length - 1 && <div className="step-line" />}
                    </div>
                ))}
            </div>
            <div className="wizard-content">
                {children}
            </div>
        </div>
    );
}
