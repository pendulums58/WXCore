-- WX25-P3-054 コードラビリンス　アークルーブル
-- 【自】：各アタックフェイズ開始時、ターン終了時まで、このシグニのパワーを＋3000し、このシグニの正面のシグニゾーンにあるシグニは能力を失う。
-- 【自】《自分ターン》《ターン１回》：対戦相手のシグニ１体が場からトラッシュに置かれたとき、あなたの場に《解明の巫女　ユキ》がいる場合、あなたのデッキの上からカードを５枚見る。その中から＜迷宮＞のシグニ１枚を公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 정면 시그니는 그때 가진 능력(얻은 것 포함)을 잃고, 뒤에 얻는 것은 가진다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetOperation(function(e)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) then return end
    aux.AddPower(e,h,3000)
    local f=h:GetFrontCard()
    if f then
      -- [まで] ターン終了時まで
      local e1=Effect.CreateEffect(h)
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_LOSE_ABILITY)
      e1:SetReset(RESET_PHASE+PHASE_END)
      f:RegisterEffect(e1)
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TO_TRASH)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg)
    return Duel.GetTurnPlayer()==tp and eg:Filter(function(x) return x:GetPreviousControler()~=tp and x:IsPreviousLocation(LOCATION_SIGNI) and x:IsType(TYPE_SIGNI) end,nil):GetCount()>0
      and Duel.GetMatchingGroup(function(x) return x:IsCardName(4092) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local a=Duel.SelectCards(tp,g:Filter(aux.ClassFilter(0,RACE_MEIKYU),nil),1,1)
    if a:GetCount()>0 then Duel.RevealCards(a) Duel.SendToHand(a) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e2)
end
