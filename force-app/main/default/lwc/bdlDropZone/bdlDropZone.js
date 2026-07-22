import { LightningElement } from 'lwc';
import BDL_Drop_Title from '@salesforce/label/c.BDL_Drop_Title';
import BDL_Drop_Hint from '@salesforce/label/c.BDL_Drop_Hint';

const ACCEPTED = ['application/pdf', 'image/'];

export default class BdlDropZone extends LightningElement {
    label = { title: BDL_Drop_Title, hint: BDL_Drop_Hint };
    isDragging = false;

    get zoneClass() {
        return this.isDragging ? 'bdl-dropzone bdl-dropzone--active' : 'bdl-dropzone';
    }

    handleDragEnter(e) { e.preventDefault(); this.isDragging = true; }
    handleDragOver(e) { e.preventDefault(); this.isDragging = true; }
    handleDragLeave(e) { e.preventDefault(); this.isDragging = false; }

    handleDrop(e) {
        e.preventDefault();
        this.isDragging = false;
        const files = Array.from(e.dataTransfer.files || []).filter(f =>
            ACCEPTED.some(t => f.type.startsWith(t))
        );
        if (files.length) this.emit(files);
    }

    handleClick() { this.refs.fileInput.click(); }

    handleKeydown(e) {
        if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); this.handleClick(); }
    }

    handleFileChange(e) {
        const files = Array.from(e.target.files || []);
        if (files.length) this.emit(files);
        e.target.value = null;
    }

    emit(files) {
        this.dispatchEvent(new CustomEvent('filesselected', { detail: { files } }));
    }
}
