import Model, { attr, hasMany } from '@warp-drive/legacy/model';

export default class AgendaItemModel extends Model {
  @attr title;

  @hasMany('session', { async: true, inverse: null }) sessions;
}
