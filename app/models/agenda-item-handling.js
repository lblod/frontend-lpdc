import Model, { belongsTo } from '@warp-drive/legacy/model';

export default class AgendaItemHandlingModel extends Model {
  @belongsTo('agenda-item', { async: true, inverse: null }) subject;
}
