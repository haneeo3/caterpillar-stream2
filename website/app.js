// Caterpillar Stream - Frontend JavaScript
// Handles video upload, listing, and deletion via AWS API Gateway

// Configuration - These will be replaced with actual values during deployment
const API_BASE_URL = 'API_GATEWAY_URL_PLACEHOLDER';

let currentVideoId = null;

// Initialize the app when the page loads
document.addEventListener('DOMContentLoaded', function() {
    loadVideos();

    // Add file input change handler
    document.getElementById('videoFile').addEventListener('change', function(event) {
        const file = event.target.files[0];
        if (file) {
            validateFile(file);
        }
    });
});

// Validate uploaded file
function validateFile(file) {
    const maxSize = 50 * 1024 * 1024; // 50MB
    const allowedTypes = ['video/mp4', 'video/webm', 'video/quicktime'];

    if (!allowedTypes.includes(file.type)) {
        showStatus('Please select a valid video file (MP4, WebM, or QuickTime).', 'error');
        return false;
    }

    if (file.size > maxSize) {
        showStatus('File size must be less than 50MB.', 'error');
        return false;
    }

    showStatus(`Ready to upload: ${file.name} (${formatFileSize(file.size)})`, 'info');
    return true;
}

// Upload video using pre-signed URL
async function uploadVideo() {
    const fileInput = document.getElementById('videoFile');
    const file = fileInput.files[0];

    if (!file) {
        showStatus('Please select a video file first.', 'error');
        return;
    }

    if (!validateFile(file)) {
        return;
    }

    const uploadBtn = document.getElementById('uploadBtn');
    const progressBar = document.getElementById('uploadProgress');
    const progressFill = document.getElementById('progressFill');

    try {
        // Disable upload button and show progress
        uploadBtn.disabled = true;
        uploadBtn.textContent = 'Uploading...';
        progressBar.style.display = 'block';
        progressFill.style.width = '0%';

        showStatus('Requesting upload URL...', 'info');

        // Step 1: Get pre-signed upload URL
        const uploadUrlResponse = await fetch(`${API_BASE_URL}/upload-url`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
            },
            body: JSON.stringify({
                filename: file.name,
                contentType: file.type,
                fileSize: file.size
            })
        });

        if (!uploadUrlResponse.ok) {
            const errorData = await uploadUrlResponse.json();
            throw new Error(errorData.error || 'Failed to get upload URL');
        }

        const uploadData = await uploadUrlResponse.json();
        progressFill.style.width = '25%';

        showStatus('Uploading video to S3...', 'info');

        // Step 2: Upload file to S3 using pre-signed URL
        const uploadResponse = await fetch(uploadData.uploadUrl, {
            method: 'PUT',
            headers: {
                'Content-Type': file.type,
            },
            body: file
        });

        if (!uploadResponse.ok) {
            throw new Error('Failed to upload video to S3');
        }

        progressFill.style.width = '100%';
        showStatus('Video uploaded successfully!', 'success');

        // Clear form and refresh video list
        fileInput.value = '';
        setTimeout(() => {
            loadVideos();
            progressBar.style.display = 'none';
            progressFill.style.width = '0%';
        }, 2000);

    } catch (error) {
        console.error('Upload error:', error);
        showStatus(`Upload failed: ${error.message}`, 'error');
        progressFill.style.width = '0%';
    } finally {
        uploadBtn.disabled = false;
        uploadBtn.textContent = 'Upload Video';
    }
}

// Load and display videos
async function loadVideos() {
    const videoList = document.getElementById('videoList');
    const refreshBtn = document.getElementById('refreshBtn');

    try {
        refreshBtn.disabled = true;
        refreshBtn.innerHTML = '<span class="loading"></span>Loading...';
        videoList.innerHTML = '<p>Loading videos...</p>';

        const response = await fetch(`${API_BASE_URL}/videos`);

        if (!response.ok) {
            throw new Error('Failed to load videos');
        }

        const data = await response.json();
        displayVideos(data.videos || []);

    } catch (error) {
        console.error('Load videos error:', error);
        videoList.innerHTML = `
            <div class="empty-state">
                <h3>Failed to load videos</h3>
                <p>${error.message}</p>
                <button onclick="loadVideos()">Try Again</button>
            </div>
        `;
    } finally {
        refreshBtn.disabled = false;
        refreshBtn.textContent = 'Refresh';
    }
}

// Display videos in grid
function displayVideos(videos) {
    const videoList = document.getElementById('videoList');

    if (videos.length === 0) {
        videoList.innerHTML = `
            <div class="empty-state">
                <h3>No videos yet</h3>
                <p>Upload your first video to get started!</p>
            </div>
        `;
        return;
    }

    videoList.innerHTML = videos.map(video => `
        <div class="video-item" onclick="playVideo('${video.id}', '${video.filename}', '${video.viewUrl}', '${video.size}', '${video.lastModified}')">
            <video class="video-thumbnail" preload="metadata">
                <source src="${video.viewUrl}#t=1" type="${video.contentType}">
                Your browser does not support the video tag.
            </video>
            <div class="video-info">
                <h3>${escapeHtml(video.filename)}</h3>
                <p>Size: ${formatFileSize(video.size)}</p>
                <p>Uploaded: ${formatDate(video.lastModified)}</p>
            </div>
        </div>
    `).join('');
}

// Play video in modal
function playVideo(videoId, filename, viewUrl, size, lastModified) {
    currentVideoId = videoId;

    const modal = document.getElementById('videoModal');
    const modalVideo = document.getElementById('modalVideo');
    const modalTitle = document.getElementById('modalVideoTitle');
    const modalDetails = document.getElementById('modalVideoDetails');

    modalVideo.src = viewUrl;
    modalTitle.textContent = filename;
    modalDetails.innerHTML = `
        Size: ${formatFileSize(size)}<br>
        Uploaded: ${formatDate(lastModified)}<br>
        Video ID: ${videoId}
    `;

    modal.style.display = 'flex';
    modalVideo.load();
}

// Close video modal
function closeModal() {
    const modal = document.getElementById('videoModal');
    const modalVideo = document.getElementById('modalVideo');

    modal.style.display = 'none';
    modalVideo.pause();
    modalVideo.src = '';
    currentVideoId = null;
}

// Delete current video
async function deleteCurrentVideo() {
    if (!currentVideoId) {
        return;
    }

    if (!confirm('Are you sure you want to delete this video? This action cannot be undone.')) {
        return;
    }

    const deleteBtn = document.getElementById('deleteBtn');

    try {
        deleteBtn.disabled = true;
        deleteBtn.textContent = 'Deleting...';

        const response = await fetch(`${API_BASE_URL}/video/${encodeURIComponent(currentVideoId)}`, {
            method: 'DELETE'
        });

        if (!response.ok) {
            const errorData = await response.json();
            throw new Error(errorData.error || 'Failed to delete video');
        }

        showStatus('Video deleted successfully!', 'success');
        closeModal();
        loadVideos();

    } catch (error) {
        console.error('Delete error:', error);
        showStatus(`Delete failed: ${error.message}`, 'error');
    } finally {
        deleteBtn.disabled = false;
        deleteBtn.textContent = 'Delete Video';
    }
}

// Show status message
function showStatus(message, type) {
    const statusElement = document.getElementById('uploadStatus');
    statusElement.textContent = message;
    statusElement.className = `status-${type}`;

    // Clear status after 5 seconds for success/info messages
    if (type === 'success' || type === 'info') {
        setTimeout(() => {
            statusElement.textContent = '';
            statusElement.className = '';
        }, 5000);
    }
}

// Utility functions
function formatFileSize(bytes) {
    if (bytes === 0) return '0 Bytes';
    const k = 1024;
    const sizes = ['Bytes', 'KB', 'MB', 'GB'];
    const i = Math.floor(Math.log(bytes) / Math.log(k));
    return parseFloat((bytes / Math.pow(k, i)).toFixed(2)) + ' ' + sizes[i];
}

function formatDate(dateString) {
    const date = new Date(dateString);
    return date.toLocaleDateString() + ' ' + date.toLocaleTimeString();
}

function escapeHtml(text) {
    const div = document.createElement('div');
    div.textContent = text;
    return div.innerHTML;
}

// Close modal when clicking outside
window.onclick = function(event) {
    const modal = document.getElementById('videoModal');
    if (event.target === modal) {
        closeModal();
    }
}