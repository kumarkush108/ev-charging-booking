import { LightningElement, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getAvailableStations from '@salesforce/apex/ChargingStationController.getAvailableStations';
import bookSession from '@salesforce/apex/ChargingStationController.bookSession';

const COLUMNS = [
    { label: 'Station', fieldName: 'Name' },
    { label: 'City', fieldName: 'City__c' },
    { label: 'Connector', fieldName: 'Connector_Type__c' },
    { label: 'Price per kWh', fieldName: 'Price_per_kWh__c', type: 'currency' }
];

export default class ChargingStationFinder extends LightningElement {
    columns = COLUMNS;
    city = '';
    selectedStationId;
    startTime;
    endTime;
    isBooking = false;
    stationsResult;
    searchTimer;

    @wire(getAvailableStations, { city: '$city' })
    wiredStations(result) {
        this.stationsResult = result;
    }

    get stations() {
        return this.stationsResult?.data ?? [];
    }

    get error() {
        return this.stationsResult?.error;
    }

    get bookDisabled() {
        return this.isBooking || !this.selectedStationId || !this.startTime || !this.endTime;
    }

    handleCityChange(event) {
        const value = event.target.value;
        clearTimeout(this.searchTimer);
        // Wait until the user stops typing before calling Apex.
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        this.searchTimer = setTimeout(() => {
            this.city = value;
        }, 300);
    }

    handleRowSelection(event) {
        this.selectedStationId = event.detail.selectedRows[0]?.Id;
    }

    handleStartChange(event) {
        this.startTime = event.target.value;
    }

    handleEndChange(event) {
        this.endTime = event.target.value;
    }

    async handleBook() {
        this.isBooking = true;
        try {
            await bookSession({
                stationId: this.selectedStationId,
                startTime: this.startTime,
                endTime: this.endTime
            });
            this.toast('Booked', 'Your charging slot is confirmed.', 'success');
            await refreshApex(this.stationsResult);
        } catch (e) {
            this.toast('Booking failed', e?.body?.message ?? 'Something went wrong.', 'error');
        } finally {
            this.isBooking = false;
        }
    }

    toast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}
