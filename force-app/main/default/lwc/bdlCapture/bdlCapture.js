import { LightningElement, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import uploadDocument from '@salesforce/apex/BDL_DeliveryProcessor.uploadDocument';
import processDocument from '@salesforce/apex/BDL_DeliveryProcessor.processDocument';
import processDelivery from '@salesforce/apex/BDL_DeliveryProcessor.processDelivery';

import BDL_Title from '@salesforce/label/c.BDL_Title';
import BDL_Subtitle from '@salesforce/label/c.BDL_Subtitle';
import BDL_CounterReadyOf from '@salesforce/label/c.BDL_CounterReadyOf';
import BDL_AddMore from '@salesforce/label/c.BDL_AddMore';
import BDL_ClearAll from '@salesforce/label/c.BDL_ClearAll';
import BDL_Process from '@salesforce/label/c.BDL_Process';
import BDL_Process_Singular from '@salesforce/label/c.BDL_Process_Singular';
import BDL_Process_PluralPrefix from '@salesforce/label/c.BDL_Process_PluralPrefix';
import BDL_Process_PluralSuffix from '@salesforce/label/c.BDL_Process_PluralSuffix';
import BDL_Analyzing from '@salesforce/label/c.BDL_Analyzing';
import BDL_ProcessingAlt from '@salesforce/label/c.BDL_ProcessingAlt';
import BDL_ReadyInfo_Singular from '@salesforce/label/c.BDL_ReadyInfo_Singular';
import BDL_ReadyInfo_PluralSuffix from '@salesforce/label/c.BDL_ReadyInfo_PluralSuffix';
import BDL_Toast_SuccessTitle from '@salesforce/label/c.BDL_Toast_SuccessTitle';
import BDL_Toast_ErrorTitle from '@salesforce/label/c.BDL_Toast_ErrorTitle';
import BDL_Toast_ProcessedSingular from '@salesforce/label/c.BDL_Toast_ProcessedSingular';
import BDL_Toast_ProcessedPluralSuffix from '@salesforce/label/c.BDL_Toast_ProcessedPluralSuffix';
import BDL_Toast_FailedSuffix from '@salesforce/label/c.BDL_Toast_FailedSuffix';
import BDL_Error_AnalysisFailed from '@salesforce/label/c.BDL_Error_AnalysisFailed';
import BDL_Error_CompanyRequired from '@salesforce/label/c.BDL_Error_CompanyRequired';

const STATUS = {
    UPLOADING: 'uploading', PROCESSING: 'processing', READY: 'ready',
    ERROR: 'error', DONE: 'done'
};
let seq = 0;

export default class BdlCapture extends LightningElement {
    @track cards = [];

    label = {
        title: BDL_Title, subtitle: BDL_Subtitle, counterReadyOf: BDL_CounterReadyOf,
        addMore: BDL_AddMore, clearAll: BDL_ClearAll, analyzing: BDL_Analyzing,
        processingAlt: BDL_ProcessingAlt
    };

    get hasCards() { return this.cards.length > 0; }
    get noCards() { return this.cards.length === 0; }
    get totalCount() { return this.cards.length; }
    get readyCount() { return this.cards.filter(c => c.status === STATUS.READY).length; }
    get processingCount() {
        return this.cards.filter(c => c.status === STATUS.UPLOADING || c.status === STATUS.PROCESSING).length;
    }
    get readyInfoText() {
        return this.readyCount > 1
            ? `${this.readyCount} ${BDL_ReadyInfo_PluralSuffix}` : BDL_ReadyInfo_Singular;
    }
    get counterBadge() { return `${this.readyCount} ${this.label.counterReadyOf} ${this.totalCount}`; }
    get cannotProcess() { return this.readyCount === 0; }
    get processButtonLabel() {
        if (this.readyCount === 0) return BDL_Process;
        if (this.readyCount === 1) return BDL_Process_Singular;
        return `${BDL_Process_PluralPrefix} ${this.readyCount} ${BDL_Process_PluralSuffix}`.trim();
    }

    handleAddMore() { this.refs.hiddenInput.click(); }
    handleHiddenInputChange(e) {
        const files = Array.from(e.target.files || []);
        if (files.length) this.ingestFiles(files);
        e.target.value = null;
    }
    handleFilesSelected(e) { this.ingestFiles(e.detail.files); }

    ingestFiles(files) {
        const newCards = files.map(file => ({
            id: `bdl-${++seq}`, file, title: file.name, contentDocumentId: null,
            status: STATUS.UPLOADING,
            company: null, siret: null, siteName: null, street: null,
            postalCode: null, city: null, country: null, siteContact: null, phone: null,
            errorMessage: null,
            accountId: null, accountStatus: null, deliveryPointId: null, deliveryPointStatus: null
        }));
        this.cards = [...this.cards, ...newCards];
        for (const card of newCards) this.uploadAndProcess(card.id, card.file);
    }

    async uploadAndProcess(cardId, file) {
        try {
            const contentDocumentId = await this.uploadFile(file);
            this.patch(cardId, { contentDocumentId, status: STATUS.PROCESSING });
            const result = await processDocument({ contentDocumentId });
            this.patch(cardId, this.resultToPatch(result));
        } catch (error) {
            this.patch(cardId, { status: STATUS.ERROR, errorMessage: this.extractError(error) });
        }
    }

    resultToPatch(result) {
        if (!result || result.status === 'error') {
            return { status: STATUS.ERROR, errorMessage: result?.errorMessage || BDL_Error_AnalysisFailed };
        }
        return {
            status: STATUS.READY,
            company: result.companyName, siret: result.siret, siteName: result.siteName,
            street: result.street, postalCode: result.postalCode, city: result.city,
            country: result.country, siteContact: result.siteContact, phone: result.phone,
            title: result.title
        };
    }

    uploadFile(file) {
        return new Promise((resolve, reject) => {
            const reader = new FileReader();
            reader.onload = () => {
                const base64 = reader.result.split(',')[1];
                uploadDocument({ fileName: file.name, base64Data: base64 }).then(resolve).catch(reject);
            };
            reader.onerror = () => reject(reader.error);
            reader.readAsDataURL(file);
        });
    }

    handleFieldChange(e) {
        const { id, field, value } = e.detail;
        this.patch(id, { [field]: value });
    }
    handleRemove(e) { this.cards = this.cards.filter(c => c.id !== e.detail.id); }
    handleClearAll() { this.cards = []; }

    handleRetry(e) {
        const card = this.cards.find(c => c.id === e.detail.id);
        if (!card) return;
        this.patch(card.id, { status: STATUS.PROCESSING, errorMessage: null });
        if (card.contentDocumentId) {
            processDocument({ contentDocumentId: card.contentDocumentId })
                .then(res => this.patch(card.id, this.resultToPatch(res)))
                .catch(err => this.patch(card.id, { status: STATUS.ERROR, errorMessage: this.extractError(err) }));
        } else if (card.file) {
            this.uploadAndProcess(card.id, card.file);
        }
    }

    async handleProcessAll() {
        const ready = this.cards.filter(c => c.status === STATUS.READY);
        if (!ready.length) return;
        const patches = new Map();
        let processed = 0;
        let failed = 0;

        for (const c of ready) {
            // Garde-fou client : la raison sociale est obligatoire côté Apex.
            // On bascule la carte concernée en erreur (message précis, éditable)
            // au lieu de laisser passer un appel voué au "Analysis failed".
            if (!c.company || !c.company.trim()) {
                patches.set(c.id, { status: STATUS.ERROR, errorMessage: BDL_Error_CompanyRequired });
                failed++;
                continue;
            }
            try {
                // On sérialise nous-mêmes en JSON : le binding Aura des types
                // Apex complexes en paramètre livrait un objet vide côté serveur.
                const res = await processDelivery({
                    inputJson: JSON.stringify({
                        companyName: c.company, siret: c.siret, siteName: c.siteName,
                        street: c.street, postalCode: c.postalCode, city: c.city,
                        country: c.country, siteContact: c.siteContact, phone: c.phone,
                        contentDocumentId: c.contentDocumentId
                    })
                });
                processed++;
                patches.set(c.id, {
                    status: STATUS.DONE,
                    accountId: res.accountId, accountStatus: res.accountStatus,
                    deliveryPointId: res.deliveryPointId, deliveryPointStatus: res.deliveryPointStatus
                });
            } catch (error) {
                failed++;
                patches.set(c.id, { status: STATUS.ERROR, errorMessage: this.extractError(error) });
            }
        }

        if (patches.size) {
            this.cards = this.cards.map(c => patches.has(c.id) ? { ...c, ...patches.get(c.id) } : c);
        }
        if (processed) {
            const msg = processed > 1
                ? `${processed} ${BDL_Toast_ProcessedPluralSuffix}` : BDL_Toast_ProcessedSingular;
            this.toast(BDL_Toast_SuccessTitle, msg, 'success');
        }
        if (failed) {
            const msg = `${failed} ${BDL_Toast_FailedSuffix}`;
            this.toast(BDL_Toast_ErrorTitle, msg, 'error');
        }
    }

    patch(id, p) { this.cards = this.cards.map(c => c.id === id ? { ...c, ...p } : c); }
    extractError(err) { return err?.body?.message || err?.message || String(err); }
    toast(title, message, variant) { this.dispatchEvent(new ShowToastEvent({ title, message, variant })); }
}