/** A signalling transport (MQTT broker, ntfy, …): a tiny publish/subscribe mailbox. */
export interface Channel {
  readonly name: string;
  /** can carry high-rate traffic (the encrypted fallback data lane); false = signalling only */
  readonly bulk?: boolean;
  connected: boolean;
  closed: boolean;
  onconnect?: () => void;
  ondisconnect?: () => void;
  onmessage?: (topic: string, payload: string) => void;
  connect(): void;
  subscribe(topic: string): void;
  /** `weak` messages (e.g. repeated hellos) may be throttled by rate-limited transports */
  publish(topic: string, payload: string, weak?: boolean): boolean;
  close(): void;
}
