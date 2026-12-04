import Model, { attr, belongsTo, hasMany } from '@warp-drive/legacy/model';

export default class GoverningBodyModel extends Model {
  @attr uri;
  @attr name;
  @attr('date') startDate;
  @attr('date') endDate;

  @belongsTo('bestuurseenheid', { async: true, inverse: null })
  administrativeUnit;
  @belongsTo('governing-body', { async: true, inverse: null })
  isTimeSpecializationOf;
  @hasMany('governing-body', { async: true, inverse: null })
  hasTimeSpecializations;
}
