let progressInterval;
let progressValue = 0;
let timeLeft = 10; // 10 saniye için ayarlandı
let totalDuration = 10000; // 10 saniye (ms)
let currentProgressType = "pickup"; // Varsayılan tip

window.addEventListener('message', function(event) {
    const data = event.data;

    if (data.type === 'showProgress') {
        if (data.show) {
            showProgressBar(data.duration || 10000, data.progressType || "pickup"); // Tip parametresi eklendi
        } else {
            hideProgressBar();
        }
    }
});

function showProgressBar(duration = 10000, progressType = "pickup") {
    const container = document.getElementById('progress-container');
    const progressFill = document.querySelector('.progress-fill');
    const progressPercentage = document.querySelector('.progress-percentage');
    const timerText = document.getElementById('timer-text');
    const progressCard = document.querySelector('.progress-card');
    const statusText = document.querySelector('.status-text');
    const progressTitle = document.getElementById('progress-title');

    container.classList.remove('hidden');
    progressCard.classList.remove('hiding');
    progressValue = 0;
    timeLeft = Math.floor(duration / 1000); // Süreyi saniyeye çevir
    totalDuration = duration;
    currentProgressType = progressType;
    
    progressFill.style.width = '0%';
    progressPercentage.textContent = '0%';
    timerText.textContent = timeLeft + ' saniye';
    
    // Progress tipine göre başlık ve metin değiştir
    if (progressType === "pickup") {
        progressTitle.textContent = "Ot Toplama";
        statusText.textContent = "Toplanıyor...";
    } else if (progressType === "convert") {
        progressTitle.textContent = "Tohum İşleme";
        statusText.textContent = "Dönüştürülüyor...";
    }

    progressInterval = setInterval(() => {
        progressValue += 1;
        progressFill.style.width = progressValue + '%';
        progressPercentage.textContent = progressValue + '%';

        // Timer güncelleme (her %10'da bir)
        if (progressValue % 10 === 0) {
            timeLeft = Math.max(0, Math.floor((totalDuration - (progressValue / 100 * totalDuration)) / 1000));
            timerText.textContent = timeLeft + ' saniye';
        }

        if (progressValue >= 100) {
            clearInterval(progressInterval);
        }
    }, duration / 100); // Süreye göre interval ayarla
}

function hideProgressBar() {
    const container = document.getElementById('progress-container');
    const progressCard = document.querySelector('.progress-card');

    progressCard.classList.add('hiding');

    setTimeout(() => {
        container.classList.add('hidden');
        progressCard.classList.remove('hiding');
    }, 300);

    if (progressInterval) {
        clearInterval(progressInterval);
    }

    progressValue = 0;
    timeLeft = 10;
    currentProgressType = "pickup";
} 