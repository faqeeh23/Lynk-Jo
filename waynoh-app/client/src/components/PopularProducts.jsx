import React from 'react';

const products = [
  {
    id: 1,
    name: 'منتج عصري',
    image: 'https://placehold.co/300x300/202644/ffffff?text=Product',
    price: '99.99 JD'
  },
  {
    id: 2,
    name: 'منتج فريد',
    image: 'https://placehold.co/300x300/202644/ffffff?text=Product',
    price: '149.99 JD'
  },
  {
    id: 3,
    name: 'منتج مميز',
    image: 'https://placehold.co/300x300/202644/ffffff?text=Product',
    price: '199.99 JD'
  },
  {
    id: 4,
    name: 'منتج جديد',
    image: 'https://placehold.co/300x300/202644/ffffff?text=Product',
    price: '299.99 JD'
  }
];

const PopularProducts = () => {
  return (
    <section className="section popular-products">
      <h2 className="section__title">منتجات رائجة</h2>
      <div className="products__container container grid">
        {products.map((product, index) => (
          <div key={product.id} className="product__card">
            <img src={product.image} alt={product.name} className="product__image" loading={index < 2 ? "eager" : "lazy"} fetchPriority={index < 2 ? "high" : "auto"} />
            <h3 className="product__name">{product.name}</h3>
            <span className="product__price">{product.price}</span>
            <button className="button product__button">أضف للسلة</button>
          </div>
        ))}
      </div>
    </section>
  );
};

export default PopularProducts;
