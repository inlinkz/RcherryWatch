import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import {
  AppSettings,
  createDefaultSettings,
  createEmptySession,
  SessionRecord
} from '../model/ArcheryModels';

const DOMAIN = 0x0001;
const TAG = 'ArcheryStorage';
const STORE_NAME = 'archery_tracker_store';
const KEY_SETTINGS = 'settings_json';
const KEY_CURRENT_SESSION = 'current_session_json';
const KEY_PAST_SESSIONS = 'past_sessions_json';
const MAX_PAST_SESSIONS = 25;

export class StorageService {
  private static instance: StorageService | null = null;
  private prefs: preferences.Preferences | null = null;

  static getInstance(): StorageService {
    if (StorageService.instance === null) {
      StorageService.instance = new StorageService();
    }
    return StorageService.instance;
  }

  async init(context: common.UIAbilityContext): Promise<void> {
    if (this.prefs !== null) {
      return;
    }
    try {
      this.prefs = await preferences.getPreferences(context, { name: STORE_NAME });
      hilog.info(DOMAIN, TAG, 'Preferences store initialized.');
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, 'Failed to init preferences: %{public}d %{public}s', err.code, err.message);
    }
  }

  async loadSettings(): Promise<AppSettings> {
    const defaults = createDefaultSettings();
    if (this.prefs === null) {
      return defaults;
    }
    try {
      const raw = await this.prefs.get(KEY_SETTINGS, '');
      const text = raw as string;
      if (text.length === 0) {
        return defaults;
      }
      const parsed = JSON.parse(text) as AppSettings;
      return {
        arrowsPerEnd: parsed.arrowsPerEnd === 6 ? 6 : 3,
        distanceMeters: parsed.distanceMeters > 0 ? parsed.distanceMeters : defaults.distanceMeters,
        archerName: parsed.archerName && parsed.archerName.length > 0 ? parsed.archerName : defaults.archerName,
        watchHand: parsed.watchHand ? parsed.watchHand : defaults.watchHand,
        sensitivity: parsed.sensitivity ? parsed.sensitivity : defaults.sensitivity,
        autoPromptScore: typeof parsed.autoPromptScore === 'boolean' ? parsed.autoPromptScore : true,
        hapticsEnabled: typeof parsed.hapticsEnabled === 'boolean' ? parsed.hapticsEnabled : true,
        trackHeartRate: typeof parsed.trackHeartRate === 'boolean' ? parsed.trackHeartRate : true,
        keepScreenOn: typeof parsed.keepScreenOn === 'boolean' ? parsed.keepScreenOn : true,
        bowCalibration: parsed.bowCalibration,
        stringCalibration: parsed.stringCalibration
      };
    } catch (error) {
      const err = error as BusinessError;
      hilog.warn(DOMAIN, TAG, 'Failed to load settings: %{public}s', err.message);
      return defaults;
    }
  }

  async saveSettings(settings: AppSettings): Promise<void> {
    if (this.prefs === null) {
      return;
    }
    try {
      await this.prefs.put(KEY_SETTINGS, JSON.stringify(settings));
      await this.prefs.flush();
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, 'Failed to save settings: %{public}s', err.message);
    }
  }

  async loadCurrentSession(arrowsPerEnd: number, distanceMeters: number): Promise<SessionRecord> {
    if (this.prefs === null) {
      return createEmptySession(arrowsPerEnd, distanceMeters);
    }
    try {
      const raw = await this.prefs.get(KEY_CURRENT_SESSION, '');
      const text = raw as string;
      if (text.length === 0) {
        return createEmptySession(arrowsPerEnd, distanceMeters);
      }
      const parsed = JSON.parse(text) as SessionRecord;
      if (!parsed.arrows) {
        parsed.arrows = [];
      }
      if (!parsed.heartRateSeries) {
        parsed.heartRateSeries = [];
      }
      if (!parsed.distanceMeters || parsed.distanceMeters <= 0) {
        parsed.distanceMeters = distanceMeters;
      }
      return parsed;
    } catch (error) {
      const err = error as BusinessError;
      hilog.warn(DOMAIN, TAG, 'Failed to load current session: %{public}s', err.message);
      return createEmptySession(arrowsPerEnd, distanceMeters);
    }
  }

  async saveCurrentSession(session: SessionRecord): Promise<void> {
    if (this.prefs === null) {
      return;
    }
    try {
      await this.prefs.put(KEY_CURRENT_SESSION, JSON.stringify(session));
      await this.prefs.flush();
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, 'Failed to save current session: %{public}s', err.message);
    }
  }

  async loadPastSessions(): Promise<SessionRecord[]> {
    if (this.prefs === null) {
      return [];
    }
    try {
      const raw = await this.prefs.get(KEY_PAST_SESSIONS, '');
      const text = raw as string;
      if (text.length === 0) {
        return [];
      }
      const parsed = JSON.parse(text) as SessionRecord[];
      if (!Array.isArray(parsed)) {
        return [];
      }
      for (let i = 0; i < parsed.length; i++) {
        if (!parsed[i].arrows) {
          parsed[i].arrows = [];
        }
        if (!parsed[i].heartRateSeries) {
          parsed[i].heartRateSeries = [];
        }
        if (!parsed[i].distanceMeters || parsed[i].distanceMeters <= 0) {
          parsed[i].distanceMeters = 18;
        }
      }
      return parsed;
    } catch (error) {
      const err = error as BusinessError;
      hilog.warn(DOMAIN, TAG, 'Failed to load past sessions: %{public}s', err.message);
      return [];
    }
  }

  async archiveSession(session: SessionRecord): Promise<SessionRecord[]> {
    const existing = await this.loadPastSessions();
    const updated: SessionRecord[] = [session];
    for (let i = 0; i < existing.length && updated.length < MAX_PAST_SESSIONS; i++) {
      updated.push(existing[i]);
    }
    if (this.prefs !== null) {
      try {
        await this.prefs.put(KEY_PAST_SESSIONS, JSON.stringify(updated));
        await this.prefs.flush();
      } catch (error) {
        const err = error as BusinessError;
        hilog.error(DOMAIN, TAG, 'Failed to save past sessions: %{public}s', err.message);
      }
    }
    return updated;
  }
}
