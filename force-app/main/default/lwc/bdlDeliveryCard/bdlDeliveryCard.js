import { LightningElement, api } from 'lwc';
import BDL_Card_Remove from '@salesforce/label/c.BDL_Card_Remove';
import BDL_Card_RemoveTooltip from '@salesforce/label/c.BDL_Card_RemoveTooltip';
import BDL_Card_Retry from '@salesforce/label/c.BDL_Card_Retry';
import BDL_Card_Company from '@salesforce/label/c.BDL_Card_Company';
import BDL_Card_Siret from '@salesforce/label/c.BDL_Card_Siret';
import BDL_Card_SiteName from '@salesforce/label/c.BDL_Card_SiteName';
import BDL_Card_Street from '@salesforce/label/c.BDL_Card_Street';
import BDL_Card_PostalCode from '@salesforce/label/c.BDL_Card_PostalCode';
import BDL_Card_City from '@salesforce/label/c.BDL_Card_City';
import BDL_Card_Country from '@salesforce/label/c.BDL_Card_Country';
import BDL_Card_SiteContact from '@salesforce/label/c.BDL_Card_SiteContact';
import BDL_Card_Phone from '@salesforce/label/c.BDL_Card_Phone';
import BDL_Card_ViewAccount from '@salesforce/label/c.BDL_Card_ViewAccount';
import BDL_Card_ViewDeliveryPoint from '@salesforce/label/c.BDL_Card_ViewDeliveryPoint';
import BDL_Status_Uploading from '@salesforce/label/c.BDL_Status_Uploading';
import BDL_Status_Processing from '@salesforce/label/c.BDL_Status_Processing';
import BDL_Status_Ready from '@salesforce/label/c.BDL_Status_Ready';
import BDL_Status_Error from '@salesforce/label/c.BDL_Status_Error';
import BDL_Status_Done from '@salesforce/label/c.BDL_Status_Done';
import BDL_Status_Idle from '@salesforce/label/c.BDL_Status_Idle';
import BDL_Result_AccountCreated from '@salesforce/label/c.BDL_Result_AccountCreated';
import BDL_Result_AccountExisting from '@salesforce/label/c.BDL_Result_AccountExisting';
import BDL_Result_PointCreated from '@salesforce/label/c.BDL_Result_PointCreated';
import BDL_Result_PointExisting from '@salesforce/label/c.BDL_Result_PointExisting';

const S = {
    UPLOADING: 'uploading', PROCESSING: 'processing', READY: 'ready',
    ERROR: 'error', DONE: 'done'
};

export default class BdlDeliveryCard extends LightningElement {
    @api card;

    label = {
        remove: BDL_Card_Remove, removeTooltip: BDL_Card_RemoveTooltip, retry: BDL_Card_Retry,
        company: BDL_Card_Company, siret: BDL_Card_Siret, siteName: BDL_Card_SiteName,
        street: BDL_Card_Street, postalCode: BDL_Card_PostalCode, city: BDL_Card_City,
        country: BDL_Card_Country, siteContact: BDL_Card_SiteContact, phone: BDL_Card_Phone,
        viewAccount: BDL_Card_ViewAccount, viewDeliveryPoint: BDL_Card_ViewDeliveryPoint
    };

    get cardClass() { return `slds-card bdl-card bdl-card--${this.card?.status || 'idle'}`; }

    get badgeClass() {
        const map = {
            [S.UPLOADING]: 'slds-theme_default', [S.PROCESSING]: 'slds-theme_info',
            [S.READY]: 'slds-theme_success', [S.ERROR]: 'slds-theme_error',
            [S.DONE]: 'slds-theme_success'
        };
        return `slds-m-left_x-small ${map[this.card?.status] || ''}`;
    }

    get statusLabel() {
        const l = {
            [S.UPLOADING]: BDL_Status_Uploading, [S.PROCESSING]: BDL_Status_Processing,
            [S.READY]: BDL_Status_Ready, [S.ERROR]: BDL_Status_Error, [S.DONE]: BDL_Status_Done
        };
        return l[this.card?.status] || BDL_Status_Idle;
    }

    get isProcessing() { return [S.UPLOADING, S.PROCESSING].includes(this.card?.status); }
    get isError() { return this.card?.status === S.ERROR; }
    get isEditable() { return this.card?.status === S.READY; }
    get isDone() { return this.card?.status === S.DONE; }

    get accountUrl() {
        return this.card?.accountId ? `/lightning/r/Account/${this.card.accountId}/view` : '#';
    }
    get deliveryPointUrl() {
        return this.card?.deliveryPointId
            ? `/lightning/r/Delivery_Point__c/${this.card.deliveryPointId}/view` : '#';
    }
    get accountResultLabel() {
        return this.card?.accountStatus === 'created'
            ? BDL_Result_AccountCreated : BDL_Result_AccountExisting;
    }
    get pointResultLabel() {
        return this.card?.deliveryPointStatus === 'created'
            ? BDL_Result_PointCreated : BDL_Result_PointExisting;
    }

    // Carte native : géocodage à l'affichage à partir du texte d'adresse.
    get mapMarkers() {
        if (!this.card?.street && !this.card?.city) return [];
        return [{
            location: {
                Street: this.card.street, PostalCode: this.card.postalCode,
                City: this.card.city, Country: this.card.country || 'France'
            },
            title: this.card.siteName || this.card.city,
            description: this.card.company || ''
        }];
    }
    get hasMap() { return this.mapMarkers.length > 0; }

    handleFieldChange(e) {
        this.dispatchEvent(new CustomEvent('fieldchange', {
            detail: { id: this.card.id, field: e.target.dataset.field, value: e.target.value }
        }));
    }
    handleRemove() {
        this.dispatchEvent(new CustomEvent('remove', { detail: { id: this.card.id } }));
    }
    handleRetry() {
        this.dispatchEvent(new CustomEvent('retry', { detail: { id: this.card.id } }));
    }
}
