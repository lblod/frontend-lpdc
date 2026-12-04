import Model, { attr } from '@warp-drive/legacy/model';

export default class SessionModel extends Model {
  @attr('date') plannedStart;
  @attr('date') startedAt;
}
