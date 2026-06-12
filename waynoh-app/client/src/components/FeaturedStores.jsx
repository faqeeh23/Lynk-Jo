import React from 'react';

const stores = [
  {
    id: 1,
    name: 'متجر الأناقة',
    logo: 'https://placehold.co/150x150/202644/ffffff?text=Store'
  },
  {
    id: 2,
    name: 'محل التقنية',
    logo: 'https://placehold.co/150x150/202644/ffffff?text=Store'
  },
  {
    id: 3,
    name: 'بيت الهدايا',
    logo: 'https://placehold.co/150x150/202644/ffffff?text=Store'
  },
  {
    id: 4,
    name: 'عالم العطور',
    logo: 'https://placehold.co/150x150/202644/ffffff?text=Store'
  },
  {
    id: 5,
    name: 'ألعاب الطفولة',
    logo: 'https://placehold.co/150x150/202644/ffffff?text=Store'
  },
  {
    id: 6,
    name: 'المطبخ الحديث',
    logo: 'https://placehold.co/150x150/202644/ffffff?text=Store'
  }
];

const FeaturedStores = () => {
  return (
    <section className="section featured-stores">
      <h2 className="section__title">متاجر مميزة</h2>
      <div className="stores__container container grid">
        {stores.map((store, index) => (
          <div key={store.id} className="store__card">
            <img src={store.logo} alt={store.name} className="store__logo" loading={index < 2 ? "eager" : "lazy"} />
            <h3 className="store__name">{store.name}</h3>
          </div>
        ))}
      </div>
    </section>
  );
};

export default FeaturedStores;
