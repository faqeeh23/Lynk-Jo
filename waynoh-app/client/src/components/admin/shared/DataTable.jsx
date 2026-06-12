import React, { useState } from 'react';
import { FaSearch } from 'react-icons/fa';
import './DataTable.css';

export default function DataTable({ 
    columns, 
    data, 
    title, 
    subtitle, 
    onSearch,
    actions
}) {
    const [searchTerm, setSearchTerm] = useState('');

    const handleSearchChange = (e) => {
        setSearchTerm(e.target.value);
        if (onSearch) onSearch(e.target.value);
    };

    return (
        <div className="admin-data-table-wrapper">
            <div className="table-header-section">
                <div className="table-titles">
                    <h2>{title}</h2>
                    {subtitle && <p>{subtitle}</p>}
                </div>
                
                <div className="table-controls">
                    {onSearch && (
                        <div className="table-search">
                            <FaSearch className="search-icon" />
                            <input 
                                type="text" 
                                placeholder="بحث..." 
                                value={searchTerm}
                                onChange={handleSearchChange}
                            />
                        </div>
                    )}
                    {actions && <div className="header-actions">{actions}</div>}
                </div>
            </div>

            <div className="table-scroll-container">
                <table className="admin-premium-table">
                    <thead>
                        <tr>
                            {columns.map((col, idx) => (
                                <th key={idx} style={col.style}>{col.header}</th>
                            ))}
                        </tr>
                    </thead>
                    <tbody>
                        {data.map((row, rowIdx) => (
                            <tr key={row.id || rowIdx}>
                                {columns.map((col, colIdx) => (
                                    <td key={colIdx} data-label={col.header}>
                                        {col.render ? col.render(row) : row[col.key]}
                                    </td>
                                ))}
                            </tr>
                        ))}
                        {data.length === 0 && (
                            <tr>
                                <td colSpan={columns.length} className="empty-row">
                                    لا توجد بيانات متاحة حالياً
                                </td>
                            </tr>
                        )}
                    </tbody>
                </table>
            </div>
        </div>
    );
}
