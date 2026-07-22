import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

import STREET from '@salesforce/schema/Delivery_Point__c.Street__c';
import POSTAL from '@salesforce/schema/Delivery_Point__c.PostalCode__c';
import CITY from '@salesforce/schema/Delivery_Point__c.City__c';
import COUNTRY from '@salesforce/schema/Delivery_Point__c.Country__c';
import NAME from '@salesforce/schema/Delivery_Point__c.Name';

import BDL_Map_Title from '@salesforce/label/c.BDL_Map_Title';
import BDL_Map_Empty from '@salesforce/label/c.BDL_Map_Empty';

const FIELDS = [STREET, POSTAL, CITY, COUNTRY, NAME];

export default class BdlDeliveryPointMap extends LightningElement {
    @api recordId;

    label = { title: BDL_Map_Title, empty: BDL_Map_Empty };

    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    record;

    get street() { return getFieldValue(this.record.data, STREET); }
    get postalCode() { return getFieldValue(this.record.data, POSTAL); }
    get city() { return getFieldValue(this.record.data, CITY); }
    get country() { return getFieldValue(this.record.data, COUNTRY) || 'France'; }
    get name() { return getFieldValue(this.record.data, NAME); }

    get hasAddress() {
        return Boolean(this.street || this.city || this.postalCode);
    }

    get mapMarkers() {
        if (!this.hasAddress) return [];
        return [{
            location: {
                Street: this.street,
                PostalCode: this.postalCode,
                City: this.city,
                Country: this.country
            },
            title: this.name || this.city,
            description: [this.street, `${this.postalCode || ''} ${this.city || ''}`.trim()]
                .filter(Boolean).join(', ')
        }];
    }
}
